# Private-Ethereum
Blockchain LAB
# Private Ethereum (Geth, Clique/PoA) — Step-by-step for Windows

This document gives a complete, copy-pasteable walkthrough to create a **private Ethereum network** on your Windows laptop using **Geth** and the **Clique (PoA)** consensus engine. It also includes instructions for creating a Git repo, what files to commit, and a recommended folder layout.

> Summary: we'll create two local nodes (node1, node2), use Clique PoA so no expensive mining is needed, create signer accounts, initialize both nodes with the same `genesis.json`, connect them via `static-nodes.json`, and run them. Finally I'll show how to commit the project to Git.

---

## Prerequisites

1. Windows 10/11 (64-bit).
2. Install **Geth (go-ethereum)** for Windows: [https://geth.ethereum.org/docs/](https://geth.ethereum.org/docs/) (download & add to PATH)
3. Install **Git** for Windows and **VS Code** or any editor.
4. Open **PowerShell** or **Windows Terminal**.

(You can also use WSL if you prefer Linux-like commands.)

---

## Project folder layout (recommended)

```
private-eth/                    # root project folder (commit to git)
├─ node1/
│  ├─ keystore/                 # created by geth
│  └─ password.txt
├─ node2/
│  ├─ keystore/
│  └─ password.txt
├─ genesis.json
├─ static-nodes.json            # added after you have enodes
├─ README.md
└─ .gitignore
```

---

## 1) Create the genesis.json (Clique PoA example)

Create `genesis.json` in project root. Copy this exact content and **do not change** `extraData` without following Clique rules.

```json
{
  "config": {
    "chainId": 1515,
    "homesteadBlock": 0,
    "eip150Block": 0,
    "eip155Block": 0,
    "eip158Block": 0,
    "byzantiumBlock": 0,
    "clique": {
      "period": 5,
      "epoch": 30000
    }
  },
  "difficulty": "1",
  "gasLimit": "8000000",
  "extradata": "0x0000000000000000000000000000000000000000000000000000000000000000",
  "alloc": {}
}
```

**Note:** We will replace `extradata` after creating the initial signer account(s). For a two-signer network, extradata must include the list of signer addresses (20 bytes each) in the right format — instructions below.

---

## 2) Create node folders & first accounts

Open PowerShell in `private-eth` and run:

```powershell
mkdir node1 node2
# create password files
"password123" | Out-File -Encoding ascii node1\password.txt
"password123" | Out-File -Encoding ascii node2\password.txt

# create accounts for each node (this will create keystore files)
geth account new --datadir node1 --password node1\password.txt
geth account new --datadir node2 --password node2\password.txt
```

Make a note of the addresses printed (like `Address: {0x...}`). We'll need them.

---

## 3) Build `extradata` for Clique genesis

Clique requires the `extradata` field to include the list of initial signers. To keep this simple:

1. Collect the **addresses** (without `0x`) created for node1 and node2. Example addresses: `0xAaBb...` and `0xCcDd...`.
2. `extradata` format: `0x` + 32 bytes zero padding + concatenated signer addresses (20 bytes each) + 65 bytes zero padding. A simple way: use an online hex tool or a small script. Example extradata (for 2 signers) looks like:

```
0x0000000000000000000000000000000000000000000000000000000000000000<20byteaddr1><20byteaddr2>00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
```

Replace `<20byteaddr1>` with address1 without `0x`, etc. After you prepare the full `extradata`, update `genesis.json` accordingly.

*(If this seems fiddly I can generate the exact `extradata` for your two addresses — paste the two addresses and I'll produce it.)*

---

## 4) Initialize both nodes with genesis

After `genesis.json` has the correct `extradata`:

```powershell
geth init --datadir node1 genesis.json
geth init --datadir node2 genesis.json
```

This creates the chain DB and attaches the genesis block to each datadir.

---

## 5) Get the enode address for each node (to create static-nodes.json)

Start **node1** temporarily to get its enode (we'll stop it after retrieving the enode):

```powershell
# start node1 with minimal flags (no mining yet)
geth --datadir node1 --networkid 1515 --http --http.api personal,eth,net,web3,admin --allow-insecure-unlock console
```

In the console run:

```
> admin.nodeInfo.enode
```

Copy the `enode://...@ip:port` string. If it shows `127.0.0.1` replace IP with your machine's LAN IP if you plan to run nodes on different machines. Then stop the process (Ctrl+C).

Repeat for **node2** (use same flags and a different console) to get node2's enode.

Now create `static-nodes.json` in the project root with the two enode strings as a JSON array, for example:

```json
[
  "enode://AAA...@127.0.0.1:30303",
  "enode://BBB...@127.0.0.1:30304"
]
```

Copy `static-nodes.json` into each node's `geth` folder (i.e. `node1\geth\static-nodes.json` and `node2\geth\static-nodes.json`). On Windows, that folder is created after `init`.

---

## 6) Start the network (one signer will run as miner/signer)

Start node1 as the signer (it will run as a signer and start producing blocks):

```powershell
geth --datadir node1 --networkid 1515 --http --http.port 8545 --port 30303 --http.api personal,eth,net,web3,miner,admin,txpool --unlock <NODE1_ADDRESS> --password node1\password.txt --allow-insecure-unlock --mine --miner.threads 1
```

Start node2 similarly (but it does not need `--mine` unless you'd like it to sign too):

```powershell
geth --datadir node2 --networkid 1515 --http --http.port 8546 --port 30304 --http.api personal,eth,net,web3,admin --unlock <NODE2_ADDRESS> --password node2\password.txt --allow-insecure-unlock
```

If everything is correct the nodes will connect (you'll see peer count and blocks being produced every `period` seconds). Use `geth attach node1\geth\ipc` or `curl` to the HTTP RPC to check chain data.

Commands to check in console:

```
> eth.blockNumber
> net.peerCount
> clique.getSigners()
```

---

## 7) Interact, deploy contracts, and add accounts

You can use **Hardhat/Truffle/Remix** configured to point to `http://127.0.0.1:8545` to deploy contracts to your private chain. Use MetaMask by importing one of the node accounts (private key from keystore) for easier UI testing. **Never** import real seed phrases.

---

## 8) Useful troubleshooting tips

* If `account unlock` fails when using HTTP RPC, ensure `--allow-insecure-unlock` is present and `--http` is set with appropriate `--http.api` entries.
* If nodes don't see each other, check firewall, P2P ports used (`30303`, `30304`), and static-nodes placement.
* If chain doesn't produce blocks, check `extradata` and signer list in genesis; only listed signers can seal blocks.

---

## 9) Git: what to commit & `.gitignore`

Create a `.gitignore` in project root with:

```
node1/geth/
node2/geth/
node1/keystore/
node2/keystore/
**/nodes/**/*
**/*.ipc
**/node_modules/
.env
```

**Commit** these files to Git:

* `genesis.json`
* `static-nodes.json`
* `README.md` (instructions)
* scripts you write to start nodes (e.g., `start-node1.ps1`, `start-node2.ps1`)

Commands to initialize git and push:

```powershell
git init
git add genesis.json static-nodes.json README.md .gitignore start-node1.ps1 start-node2.ps1
git commit -m "Initial private Ethereum network (Clique) setup"
# create remote and push as usual
```

**Important:** Do NOT commit `node1/keystore` or any `password.txt` containing real passwords/keys. Use `.gitignore` to avoid leaking secrets.

---

## 10) Example PowerShell start scripts (safe to commit)

`start-node1.ps1`:

```powershell
geth --datadir node1 --networkid 1515 --http --http.port 8545 --port 30303 --http.api personal,eth,net,web3,miner,admin,txpool --unlock <NODE1_ADDRESS> --password node1\password.txt --allow-insecure-unlock --mine --miner.threads 1
```

`start-node2.ps1`:

```powershell
geth --datadir node2 --networkid 1515 --http --http.port 8546 --port 30304 --http.api personal,eth,net,web3,admin --unlock <NODE2_ADDRESS> --password node2\password.txt --allow-insecure-unlock
```

Replace `<NODE1_ADDRESS>` / `<NODE2_ADDRESS>` with the addresses (or keep them as placeholders and fill locally — do not commit actual private keys).

---

## Next steps I can help with (choose any):

* I can generate the exact `extradata` if you paste both node addresses.
* I can produce a ready-to-commit repo (README + start scripts + `.gitignore`) you can `git clone`.
* Walk you through deploying a sample ERC-20 contract to this private chain using Hardhat.

---

If you want me to produce the exact `extradata` now, paste your two addresses (the `0x...` strings) and I will return the correctly formatted `extradata` string to paste into `genesis.json`.

---

*References used while preparing this guide: Geth docs (Private network & CLI), Clique PoA examples, ConsenSys geth PoA tutorial and various community tutorials.*
