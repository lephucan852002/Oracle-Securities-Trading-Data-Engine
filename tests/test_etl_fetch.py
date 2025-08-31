import os
# This test ensures the seeds file exists
def test_symbols_file():
    assert os.path.exists('data/seeds/symbols_sp500.txt')
    with open('data/seeds/symbols_sp500.txt') as f:
        lines = [l.strip() for l in f if l.strip()]
    assert len(lines) >= 1
