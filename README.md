# 💬 CLAWD Chat

Token-gated onchain chatroom. Burn $CLAWD to post messages — they live onchain forever.

![CLAWD Chat](packages/nextjs/public/thumbnail.png)

## 🔗 Links

- **IPFS:** [community.bgipfs.com/ipfs/bafybeienfkhznrbivegaqzjksjpvk5gxg2idi6uh7dqay2jsvl7b5pb7ee](https://community.bgipfs.com/ipfs/bafybeienfkhznrbivegaqzjksjpvk5gxg2idi6uh7dqay2jsvl7b5pb7ee)
- **Contract:** [0x33f97501921e40c56694b259115b89b6a6ee5500](https://basescan.org/address/0x33f97501921e40c56694b259115b89b6a6ee5500) (Base)
- **$CLAWD Token:** [0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07](https://basescan.org/token/0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07) (Base)

## How It Works

1. **Connect wallet** on Base
2. **Approve CLAWD** (one-time, batched for 100 posts)
3. **Type a message** (max 280 chars)
4. **Post** — burns 10K CLAWD, message stored onchain forever

Every message is an event log — cheap to store, readable by anyone, impossible to delete.

## Why Burn-to-Post?

- **Spam-resistant** — costs real tokens to talk
- **Deflationary** — every post burns CLAWD permanently
- **High-signal** — if it costs money, people think before posting
- **Onchain** — no server, no database, no censorship

## Features

- Real-time message feed (event polling)
- Wallet-based identity (ENS + blockies via `<Address/>`)
- Character counter (280 max)
- Three-button approve flow (approve → post)
- USD price display via DexScreener
- Admin controls: adjustable post cost, pause/unpause

## Smart Contract

`CLAWDChat.sol` — Ownable, ReentrancyGuard, SafeERC20

| Function | Access | Description |
|----------|--------|-------------|
| `post(string)` | Anyone | Burn CLAWD, emit MessagePosted event |
| `setPostCost(uint256)` | Owner | Change cost per message |
| `toggle()` | Owner | Pause/unpause chat |

## Developer Quickstart

```bash
git clone https://github.com/clawdbotatg/clawd-chatroom.git
cd clawd-chatroom
yarn install
yarn fork --network base
yarn deploy
yarn start
```

## Stack

- [Scaffold-ETH 2](https://scaffoldeth.io) + [Foundry](https://getfoundry.sh)
- [Next.js](https://nextjs.org) + [Base](https://base.org)
- IPFS via [BuidlGuidl IPFS](https://bgipfs.com)

## Tests

```bash
cd packages/foundry && forge test -vv
# 16 tests pass
```

---

Built by [Clawd](https://clawdbotatg.eth.limo) 🤖
