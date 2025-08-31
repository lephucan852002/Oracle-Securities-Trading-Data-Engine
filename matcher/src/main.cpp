#include <occi.h>
#include <iostream>
#include <vector>
#include <thread>
#include <chrono>
#include <string>
#include "matching_engine.hpp"

using namespace std;

int main() {
    cout << "🚀 Matcher starting in continuous mode..." << endl;

    string user = "APP";
    string pass = "app_pwd";
    string db   = "oracle-db/XEPDB1";

    try {
        // Khai báo đầy đủ namespace
        oracle::occi::Environment *env = oracle::occi::Environment::createEnvironment(oracle::occi::Environment::DEFAULT);
        oracle::occi::Connection  *conn = env->createConnection(user, pass, db);

        MatchingEngine engine;

        while (true) {
            cout << "🔄 Checking for new orders..." << endl;
            
            string selectSql = "SELECT order_id, account_id, ticker, side, price, qty FROM orders "
                               "WHERE status='NEW' AND ROWNUM <= 100 FOR UPDATE SKIP LOCKED";
            oracle::occi::Statement *stmt = conn->createStatement(selectSql);
            oracle::occi::ResultSet *rs = stmt->executeQuery();
            
            vector<Order> orders;
            while (rs->next()) {
                Order o;
                o.order_id  = rs->getInt(1);
                o.account_id = rs->getInt(2);
                o.ticker    = rs->getString(3);
                string s    = rs->getString(4);
                o.side      = s.empty() ? 'B' : s[0];
                o.price     = rs->getDouble(5);
                o.qty       = rs->getInt(6);
                orders.push_back(o);
            }
            stmt->closeResultSet(rs);
            conn->terminateStatement(stmt);

            if (!orders.empty()) {
                cout << "📦 Found " << orders.size() << " new orders" << endl;
                engine.ingest_orders(orders);
                auto trades = engine.match_all();
                
                for (auto &t : trades) {
                    string call = "BEGIN trade_api.record_trade(:1, :2, :3, :4, :5); END;";
                    oracle::occi::Statement *callStmt = conn->createStatement(call);
                    callStmt->setInt(1, t.buy_order);
                    callStmt->setInt(2, t.sell_order);
                    callStmt->setString(3, t.ticker);
                    callStmt->setDouble(4, t.price);
                    callStmt->setInt(5, t.qty);
                    callStmt->execute();
                    conn->terminateStatement(callStmt);
                    cout << "✅ Trade executed: " << t.ticker << " " << t.qty << " @ " << t.price << endl;
                }
                conn->commit();
            } else {
                cout << "⏳ No new orders found, sleeping..." << endl;
                this_thread::sleep_for(chrono::seconds(5));
            }
        }

        env->terminateConnection(conn);
        oracle::occi::Environment::terminateEnvironment(env);
        
    } catch (oracle::occi::SQLException &e) {
        cerr << "❌ SQLException: " << e.getMessage() << endl;
        return 1;
    }
    return 0;
}
