@echo off
geth --datadir data ^
  --networkid 2025 ^
  --http ^
  --http.addr "127.0.0.1" ^
  --http.port 8545 ^
  --http.api "eth,net,web3,personal,miner" ^
  --allow-insecure-unlock ^
  --mine ^
  --miner.etherbase="0x5dfe3bb16304BFDd610b5F9F764f2596197CA524" ^
  --verbosity 3
pause
