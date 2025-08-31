#include "../include/matching_engine.hpp"
#include <algorithm>

MatchingEngine::MatchingEngine() {}
MatchingEngine::~MatchingEngine() {}

void MatchingEngine::ingest_orders(const std::vector<Order>& orders) {
  std::lock_guard<std::mutex> lk(mtx);
  for (const auto &o : orders) {
    if (o.side == 'B') bids[o.ticker].push_back(o);
    else asks[o.ticker].push_back(o);
  }
}

void MatchingEngine::sort_book(std::vector<Order>& book, bool is_bid) {
  if (is_bid) {
    std::sort(book.begin(), book.end(), [](const Order &a, const Order &b){
      if (a.price != b.price) return a.price > b.price;
      return a.order_id < b.order_id;
    });
  } else {
    std::sort(book.begin(), book.end(), [](const Order &a, const Order &b){
      if (a.price != b.price) return a.price < b.price;
      return a.order_id < b.order_id;
    });
  }
}

std::vector<Trade> MatchingEngine::match_all() {
  std::vector<Trade> trades;
  std::lock_guard<std::mutex> lk(mtx);
  for (auto &p : bids) {
    const std::string &ticker = p.first;
    auto &bbook = p.second;
    auto &abook = asks[ticker];
    sort_book(bbook, true);
    sort_book(abook, false);
    size_t ib = 0, ia = 0;
    while (ib < bbook.size() && ia < abook.size()) {
      if (bbook[ib].price >= abook[ia].price) {
        long qty = std::min(bbook[ib].qty, abook[ia].qty);
        double price = (bbook[ib].price + abook[ia].price) / 2.0;
        trades.push_back({bbook[ib].order_id, abook[ia].order_id, ticker, price, qty});
        bbook[ib].qty -= qty;
        abook[ia].qty -= qty;
        if (bbook[ib].qty == 0) ib++;
        if (abook[ia].qty == 0) ia++;
      } else break;
    }
    // remove fully filled orders from front
    auto prune = [](std::vector<Order> &vec){
      std::vector<Order> out;
      for (auto &o: vec) if (o.qty > 0) out.push_back(o);
      vec.swap(out);
    };
    prune(bbook); prune(abook);
  }
  return trades;
}
