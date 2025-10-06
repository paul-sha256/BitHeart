# 🧡 BitHeart Protocol

### Transparent Charitable Giving Infrastructure Secured by Bitcoin Finality

---

## 🧭 Overview

**BitHeart Protocol** redefines philanthropy in the blockchain era by anchoring charitable giving to **Bitcoin’s immutable finality** via the **Stacks Layer 2**. It introduces **NFT-driven donation campaigns**, **automated milestone rewards**, and **verifiable fund routing**, ensuring transparency, trust, and permanent on-chain proof of social impact.

Through **Clarity smart contracts**, BitHeart creates a decentralized ecosystem where every contribution is **provably allocated**, every campaign is **time-bound and auditable**, and every act of giving is **immortalized as an NFT**.

---

## ⚙️ System Overview

### Core Principles

* **Transparency** – Every donation, NFT transfer, and reward is recorded on-chain, Bitcoin-finalized, and auditable.
* **Accountability** – Funds are routed automatically to registered charities with cryptographic proof.
* **Engagement** – Contributors receive **impact NFTs** and milestone-based rewards that reflect verified impact.
* **Composability** – Campaigns, NFTs, and milestone rewards interoperate seamlessly within the Stacks ecosystem.

### Key Features

| Feature                         | Description                                                                                       |
| ------------------------------- | ------------------------------------------------------------------------------------------------- |
| **Impact NFTs**                 | Minted to represent participation or contribution in a campaign.                                  |
| **Charity Campaigns**           | Decentralized fundraising efforts with goal tracking, deadlines, and automatic state transitions. |
| **Donation Routing**            | A fixed percentage of each NFT sale automatically routed to the registered charity address.       |
| **Milestone Rewards**           | Dynamic reward NFTs unlocked when contribution thresholds are reached.                            |
| **On-chain Analytics**          | Transparent campaign metrics: progress, participation, NFT counts, and funding ratios.            |
| **Pause & Governance Controls** | Owner-controlled operational pause mechanisms for security and stability.                         |

---

## 🧩 Contract Architecture

### Core Modules

1. **NFT Core**

   * Handles minting, transfers, listings, and purchases.
   * Implements embedded donation routing on each NFT trade.
   * Maintains immutable metadata for provenance and categorization.

2. **Charity Campaigns**

   * Manages the lifecycle of campaigns: creation, donation tracking, and closure.
   * Tracks campaign-specific NFTs, user participation, and raised funds.
   * Allows both **STX** and **NFT** donations with valuation tracking.

3. **Milestone & Rewards**

   * Defines progressive milestones per campaign.
   * Issues **reward NFTs** to donors upon achieving contribution thresholds.
   * Automatically updates milestone states and user reward records.

4. **Administrative Controls**

   * Contract owner can configure:

     * `charity-address`
     * `donation-percentage`
     * Pause/unpause contract operations
   * Enables secure and auditable contract management.

---

## 🧠 Data Model

### Global State Variables

| Variable              | Description                                         |
| --------------------- | --------------------------------------------------- |
| `total-nfts`          | Total NFTs minted under the protocol.               |
| `charity-address`     | Principal address receiving routed donations.       |
| `donation-percentage` | % of each NFT sale routed automatically to charity. |
| `total-donations`     | Aggregate amount of all STX donations.              |
| `campaign-counter`    | Incremental counter for campaign indexing.          |
| `paused`              | Emergency flag to pause contract operations.        |

### Data Maps

| Map                           | Purpose                                                        |
| ----------------------------- | -------------------------------------------------------------- |
| `nft-owners`                  | Tracks NFT ownership by token ID.                              |
| `token-uri`                   | Stores NFT metadata URI.                                       |
| `nft-price`                   | NFT listing price for marketplace interactions.                |
| `nft-metadata`                | Immutable record of creator, timestamp, and category.          |
| `charity-campaigns`           | Core campaign metadata (goal, raised, deadline, etc.).         |
| `campaign-nfts`               | NFTs associated with each campaign.                            |
| `user-campaign-participation` | Tracks user-specific campaign contributions and NFT donations. |
| `campaign-milestones`         | Defines reward checkpoints within a campaign.                  |
| `user-rewards`                | NFTs rewarded to users for milestone achievements.             |
| `user-donations`              | Historical record of STX donations per user per campaign.      |

---

## 🔁 Donation Data Flow

### 1. NFT Donation Route

```
User → Mint NFT → List for Sale → Buy NFT → Protocol Auto-Routes Donation
             ↘                      ↘
            NFT Metadata        Donation % to Charity Address
```

* A fixed percentage (`donation-percentage`) of each NFT sale is transferred directly to the designated charity.
* The rest is routed to the seller.
* The event updates both global and campaign-specific donation metrics.

### 2. Campaign Donation Route

```
User → Donate STX / NFT → Charity Campaign → Proof Recorded On-Chain
                ↘
           Update Participation, Milestones, and Rewards
```

* Direct STX or NFT donations increment campaign’s `raised` value.
* NFT donations are evaluated at listing price (if available).
* Milestone achievements trigger the minting of reward NFTs.

---

## 🧱 Contract Functions Overview

### Public Entry Points

| Category       | Function                                                                                  | Purpose                                          |
| -------------- | ----------------------------------------------------------------------------------------- | ------------------------------------------------ |
| **NFT Core**   | `mint`, `transfer`, `list-for-sale`, `buy-nft`                                            | Core NFT operations and donation routing         |
| **Campaigns**  | `create-charity-campaign`, `donate-to-campaign`, `donate-nft-to-campaign`, `end-campaign` | Lifecycle management of charitable campaigns     |
| **Milestones** | `add-campaign-milestone`, `check-and-claim-milestone-reward`                              | Manage milestone goals and user reward minting   |
| **Analytics**  | `generate-campaign-report`                                                                | Fetch campaign statistics and progress           |
| **Admin**      | `set-charity-address`, `set-donation-percentage`, `toggle-pause`                          | Owner-only configuration and operational control |

---

## 🔐 Security Considerations

* **Bitcoin Finality**: Every state transition is anchored via Stacks’ settlement on Bitcoin, ensuring immutability.
* **Owner-Governed Safety Controls**: The contract includes a `paused` flag for emergency halts.
* **Fund Routing Integrity**: Direct STX transfers ensure no custody by intermediaries.
* **Bounded List Operations**: Strict limits (max 100 entries per list) prevent gas exhaustion and overflow attacks.
* **Error-Guarded Execution**: Comprehensive `asserts!` and `unwrap!` checks ensure predictable transaction failure states.

---

## 📊 Example Use Cases

* **Transparent Disaster Relief Funds** – Trace every donation, NFT contribution, and disbursement on-chain.
* **University or NGO Endowments** – Enable on-chain donation campaigns with verifiable impact tracking.
* **Community-Driven Social Projects** – Use NFTs as digital proof of participation and milestone recognition.

---

## 🧱 Technical Stack

| Layer                | Technology                                                 |
| -------------------- | ---------------------------------------------------------- |
| Base Layer           | Bitcoin                                                    |
| Smart Contract Layer | Stacks                                                     |
| Contract Language    | Clarity                                                    |
| Token Standard       | SIP-009 Compatible NFT                                     |
| Data Anchoring       | Bitcoin Final Settlement                                   |
| Frontend             | (Optional) React / Next.js dApp with Stacks.js integration |

---

## 📈 Future Extensions

* Integration with **TrustNet** or **BitGov** for DAO-based governance of campaign approvals.
* Cross-chain donation verification with **sBTC** routing.
* Enhanced reward tiers using dynamic NFT metadata (on-chain SVGs).
* Oracle feeds for **off-chain impact verification** (e.g., beneficiary confirmations).

---

## 🧾 License

This project is released under the **MIT License** — open for modification, extension, and deployment within the Stacks ecosystem.
