#pragma once
#include <vector>
#include <string>
#include <mutex>
#include <map>

struct Order {
  long order_id;
  long account_id;
  std::string ticker;
  char side;
  double price;
  long qty;
  long ts_epoch;
};

struct Trade {
  long buy_order;
  long sell_order;
  std::string ticker;
  double price;
  long qty;
};

class MatchingEngine {
public:
  MatchingEngine();
  ~MatchingEngine();
  // ingest orders pulled from DB
  void ingest_orders(const std::vector<Order>& orders);
  // perform matching and return trades
  std::vector<Trade> match_all();
private:
  std::mutex mtx;
  // simple in-memory book per ticker: bids and asks vectors
  std::map<std::string, std::vector<Order>> bids;
  std::map<std::string, std::vector<Order>> asks;
  void sort_book(std::vector<Order>& book, bool is_bid);
};
