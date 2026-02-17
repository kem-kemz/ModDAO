# ModDAO

A decentralized autonomous organization (DAO) for social network content moderation, built on the Stacks blockchain using Clarity smart contracts. ModDAO enables communities to govern their own content policies through stake-weighted voting, transparent moderation actions, and an on-chain appeals process.

---

## Table of Contents

- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions Documentation](#contract-functions-documentation)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)

---

## Features

**Stake-Weighted Governance**
Community members stake `mod-token` governance tokens to earn proportional voting power. The more tokens staked, the greater the influence a participant has over policy proposals and moderation decisions.

**Content Policy Proposals**
Any staker meeting the minimum stake threshold can submit proposals to create or amend community standards. Four proposal types are supported: content policy updates, community standards, moderator appointments, and stake-slashing actions.

**Community Standards Enforcement**
Passed policy and standard proposals are automatically recorded on-chain as active community standards, creating an immutable, auditable rulebook for the platform.

**Moderation Action System**
Designated moderators can issue four classes of actions against rule-breaking accounts: warnings, mutes, bans, and content removal. All actions are recorded on-chain with reasons and timestamps.

**On-Chain Content Reporting**
Community members with sufficient stake can submit content reports categorized as spam, hate speech, misinformation, harassment, or illegal content. Duplicate reports from the same address are prevented.

**Decentralized Appeals Process**
Users subject to moderation actions can file an on-chain appeal. The broader staking community votes on the appeal; if it passes quorum and approval thresholds, the original action is automatically revoked.

**Stake Slashing for Bad Actors**
The DAO can pass a dedicated slash proposal to burn 10% of a bad actor's staked tokens, simultaneously reducing their voting power and reputation score.

**Reputation Tracking**
Each registered participant maintains a reputation score on-chain. Slashing events reduce reputation, providing a persistent record of governance history.

**DAO-Gated Moderator Appointments**
New moderators can only be granted their role after a successful community vote via a `MODERATOR`-type proposal, preventing unilateral appointment of privileged accounts.

**Transparent Ownership Transfer**
Contract ownership can be transferred to a new principal, enabling progressive decentralization over time.

---

## Technical Specifications

| Property | Value |
|---|---|
| Blockchain | Stacks |
| Smart Contract Language | Clarity 3 |
| Epoch | Latest |
| Toolchain | Clarinet |
| Test Framework | Vitest (via Clarinet JS SDK) |
| Governance Token | `mod-token` (fungible token) |
| Policy Voting Duration | 1,008 blocks (~7 days at 10 min/block) |
| Appeal Voting Duration | 504 blocks (~3.5 days at 10 min/block) |
| Minimum Quorum | 10% of total staked supply |
| Minimum Approval | 51% of votes cast |
| Minimum Stake to Propose | 100 mod-tokens |
| Minimum Stake to Report | 10 mod-tokens |
| Slash Percentage | 10% of target's staked balance |
| Initial Moderator Slots | Up to 5 principals at initialization |

### Error Codes

| Code | Constant | Description |
|---|---|---|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ALREADY-INITIALIZED | Contract has already been initialized |
| u102 | ERR-NOT-INITIALIZED | Contract has not been initialized yet |
| u103 | ERR-INVALID-AMOUNT | Amount is zero or otherwise invalid |
| u104 | ERR-INSUFFICIENT-BALANCE | Caller balance is too low |
| u105 | ERR-PROPOSAL-NOT-FOUND | No proposal exists with that ID |
| u106 | ERR-PROPOSAL-EXPIRED | Voting window has closed |
| u107 | ERR-PROPOSAL-NOT-ACTIVE | Proposal is not in the ACTIVE state |
| u108 | ERR-ALREADY-VOTED | Caller has already voted on this item |
| u109 | ERR-VOTING-NOT-ENDED | Voting period has not yet concluded |
| u110 | ERR-PROPOSAL-NOT-PASSED | Proposal did not achieve quorum/approval |
| u111 | ERR-ALREADY-EXECUTED | Proposal or action has already been executed |
| u112 | ERR-APPEAL-NOT-FOUND | No appeal exists with that ID |
| u113 | ERR-APPEAL-EXPIRED | Appeal voting window has closed |
| u114 | ERR-ALREADY-APPEALED | An appeal for this action already exists |
| u115 | ERR-ZERO-STAKE | Caller has no staked tokens |
| u116 | ERR-REPORT-NOT-FOUND | No content report exists with that ID |
| u117 | ERR-ALREADY-REPORTED | Caller already submitted a report for this content |
| u118 | ERR-USER-NOT-FOUND | No staker record exists for this principal |
| u119 | ERR-USER-BANNED | Banned users may not perform this action |
| u120 | ERR-ALREADY-STAKED | Duplicate staking attempt detected |
| u121 | ERR-CONTENT-NOT-FOUND | No community standard found with that ID |
| u122 | ERR-INVALID-CATEGORY | Report category is not a recognized value |
| u123 | ERR-SLASH-AMOUNT-INVALID | Computed slash amount would be zero |

### Proposal Types

| Constant | Value | Description |
|---|---|---|
| PROPOSAL-TYPE-POLICY | u1 | Amend or create a content policy rule |
| PROPOSAL-TYPE-STANDARD | u2 | Enact a community behavioral standard |
| PROPOSAL-TYPE-MODERATOR | u3 | Appoint a new moderator |
| PROPOSAL-TYPE-SLASH | u4 | Slash a bad actor's staked tokens |

### Moderation Action Types

| Constant | Value | Description |
|---|---|---|
| ACTION-WARN | u1 | Issue a formal warning |
| ACTION-MUTE | u2 | Prevent a user from posting |
| ACTION-BAN | u3 | Permanently ban a user |
| ACTION-REMOVE-CONTENT | u4 | Remove specific content |

### Report Categories

| Constant | Value | Description |
|---|---|---|
| CATEGORY-SPAM | u1 | Unsolicited or repetitive content |
| CATEGORY-HATE | u2 | Hate speech or discriminatory content |
| CATEGORY-MISINFORMATION | u3 | False or misleading information |
| CATEGORY-HARASSMENT | u4 | Targeted harassment of individuals |
| CATEGORY-ILLEGAL | u5 | Unlawful content |

---

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/stacks/clarinet) v2.x or later
- Node.js v18 or later
- npm or yarn

### Setup

1. Clone the repository:

```bash
git clone <repository-url>
cd ModDAO/ModDAO_contract
```

2. Install JavaScript dependencies:

```bash
npm install
```

3. Verify the Clarity contract passes static analysis:

```bash
clarinet check
```

4. Run the test suite:

```bash
npm test
```

---

## Usage Examples

The examples below use the Clarinet console (`clarinet console`) or the Clarinet JS SDK for scripted interactions.

### Initialize the Contract

The deployer must call `initialize` exactly once to mint the initial governance token supply and register starting moderators.

```clarity
(contract-call? .ModDAO initialize
    u1000000
    (list
        'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
        'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    )
)
```

### Stake Tokens to Gain Voting Power

A user must hold `mod-token` and stake them to receive voting weight.

```clarity
;; Stake 500 mod-tokens
(contract-call? .ModDAO stake u500)
```

### Create a Content Policy Proposal

Any staker with at least 100 tokens staked may submit a proposal.

```clarity
(contract-call? .ModDAO create-proposal
    "Ban coordinated inauthentic behavior"
    "Accounts that operate in coordinated networks to artificially amplify content shall be subject to permanent ban."
    u1
)
```

### Vote on a Proposal

```clarity
;; Vote in favor of proposal ID 1
(contract-call? .ModDAO vote-on-proposal u1 true)

;; Vote against proposal ID 1
(contract-call? .ModDAO vote-on-proposal u1 false)
```

### Finalize a Proposal After Voting Ends

Anyone may call this after the voting window closes.

```clarity
(contract-call? .ModDAO finalize-proposal u1)
```

### Report Content

```clarity
(contract-call? .ModDAO report-content
    "post-abc123"
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    u4
    "User sent repeated threatening messages targeting another community member."
)
```

### Issue a Moderation Action (Moderator Only)

```clarity
;; Issue a 7-day mute
(contract-call? .ModDAO issue-mod-action
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    u2
    "Repeated harassment violations over 48-hour period."
)
```

### File an Appeal

The affected user can appeal while the action is still active.

```clarity
(contract-call? .ModDAO appeal-action
    u3
    "The reported posts were satire, not genuine harassment. I request review."
)
```

### Vote on an Appeal

```clarity
;; Support the appellant (vote to overturn the action)
(contract-call? .ModDAO vote-on-appeal u1 true)
```

### Propose and Execute a Stake Slash

```clarity
;; Step 1: Create a slash proposal
(contract-call? .ModDAO create-proposal
    "Slash stake of repeat bad actor"
    "Principal ST2NEB84ASENDXKYGJPQW86YXQCEFEX2ZQPG87ND has repeatedly violated community standards despite three prior warnings and a mute."
    u4
)

;; Step 2: Community votes on proposal ID 2
(contract-call? .ModDAO vote-on-proposal u2 true)

;; Step 3: Finalize after voting period
(contract-call? .ModDAO finalize-proposal u2)

;; Step 4: Execute the slash (moderator or owner)
(contract-call? .ModDAO slash-stake
    'ST2NEB84ASENDXKYGJPQW86YXQCEFEX2ZQPG87ND
    u2
)
```

### Read Contract State

```clarity
;; Check contract-wide statistics
(contract-call? .ModDAO get-contract-info)

;; Check a user's staker profile
(contract-call? .ModDAO get-staker 'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5)

;; Check whether a proposal currently meets pass thresholds
(contract-call? .ModDAO would-proposal-pass u1)

;; Fetch a community standard
(contract-call? .ModDAO get-community-standard u1)
```

---

## Contract Functions Documentation

### Initialization

#### `initialize`
```
(initialize (initial-supply uint) (initial-moderators (list 5 principal))) -> (response bool uint)
```
One-time setup function. Mints `initial-supply` governance tokens to the deployer, registers the deployer as the first staker/moderator (reputation 100), and registers up to 5 additional initial moderators. Can only be called by the contract owner and only once.

---

### Staking

#### `stake`
```
(stake (amount uint)) -> (response bool uint)
```
Transfers `amount` of `mod-token` from the caller's wallet into the contract escrow, increasing the caller's on-chain stake weight. Banned principals cannot stake.

#### `unstake`
```
(unstake (amount uint)) -> (response bool uint)
```
Returns `amount` of `mod-token` from contract escrow to the caller. The caller's stake weight is reduced accordingly. Caller must have sufficient staked balance.

---

### Proposals

#### `create-proposal`
```
(create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (proposal-type uint)) -> (response uint uint)
```
Creates a new proposal. Returns the new proposal ID. Requires at least `MIN-STAKE-TO-PROPOSE` (100) tokens staked. Voting window lasts `POLICY-VOTING-DURATION` (1,008) blocks from the current block height.

#### `vote-on-proposal`
```
(vote-on-proposal (proposal-id uint) (vote-for bool)) -> (response bool uint)
```
Casts a stake-weighted vote on an active proposal. Each principal may only vote once per proposal. Voting weight equals the caller's current staked token balance.

#### `finalize-proposal`
```
(finalize-proposal (proposal-id uint)) -> (response uint uint)
```
Evaluates a proposal after its voting window closes. Sets status to `PASSED` (u2) or `REJECTED` (u3) based on quorum and approval thresholds. Automatically records passing POLICY and STANDARD proposals in the `community-standards` map. Returns the new status code.

#### `execute-proposal`
```
(execute-proposal (proposal-id uint)) -> (response bool uint)
```
Marks a `PASSED` proposal as `EXECUTED`. Restricted to the contract owner and registered moderators. Prevents re-execution of already-executed proposals.

---

### Content Reporting

#### `report-content`
```
(report-content (content-id (string-ascii 100)) (content-owner principal) (category uint) (description (string-ascii 300))) -> (response uint uint)
```
Submits a new content report. Returns the new report ID. Requires at least `MIN-STAKE-TO-REPORT` (10) tokens staked. Each principal can submit at most one report per unique `content-id`. Category must be one of the five valid report categories (u1 through u5).

#### `resolve-report`
```
(resolve-report (report-id uint) (upheld bool)) -> (response bool uint)
```
Marks a content report as resolved. The `upheld` flag records whether the report was determined to be valid. Restricted to the contract owner and moderators.

---

### Moderation Actions

#### `issue-mod-action`
```
(issue-mod-action (target principal) (action-type uint) (reason (string-ascii 300))) -> (response uint uint)
```
Issues a moderation action against `target`. Returns the new action ID. Automatically updates the target's `user-status` record (increments warning count, sets mute or ban flags). Ban actions also update the `stakers` map to prevent the target from participating in governance. Restricted to the contract owner and moderators.

#### `revoke-mod-action`
```
(revoke-mod-action (action-id uint)) -> (response bool uint)
```
Deactivates a moderation action. If the original action was a ban or mute, the corresponding status flags are cleared. Restricted to the contract owner and moderators.

---

### Stake Slashing

#### `slash-stake`
```
(slash-stake (target principal) (slash-proposal-id uint)) -> (response uint uint)
```
Burns 10% of `target`'s staked token balance. Requires a previously passed, unexecuted proposal of type `PROPOSAL-TYPE-SLASH` (u4). Also reduces the target's reputation by 10 points (minimum 0). Returns the amount slashed. Marks the slash proposal as executed to prevent double-slashing.

---

### Appeals

#### `appeal-action`
```
(appeal-action (action-id uint) (reason (string-ascii 300))) -> (response uint uint)
```
Files an appeal against an active moderation action. Only the principal targeted by the original action may appeal. Appeal voting window lasts `APPEAL-VOTING-DURATION` (504) blocks.

#### `vote-on-appeal`
```
(vote-on-appeal (appeal-id uint) (support-appellant bool)) -> (response bool uint)
```
Casts a stake-weighted vote on an active appeal. The appellant cannot vote on their own appeal. Banned principals cannot vote.

#### `finalize-appeal`
```
(finalize-appeal (appeal-id uint)) -> (response uint uint)
```
Evaluates an appeal after its voting window closes. If quorum and approval thresholds are met, the status is set to `PASSED` and the original moderation action is automatically revoked. Returns the new appeal status code.

---

### Moderator Management

#### `grant-moderator`
```
(grant-moderator (candidate principal) (proposal-id uint)) -> (response bool uint)
```
Grants the moderator role to `candidate`. Requires a previously passed, unexecuted proposal of type `PROPOSAL-TYPE-MODERATOR` (u3). Banned principals cannot be granted the moderator role. Marks the proposal as executed.

#### `revoke-moderator`
```
(revoke-moderator (moderator principal)) -> (response bool uint)
```
Removes the moderator role from the specified principal. Restricted to the contract owner only.

#### `deactivate-standard`
```
(deactivate-standard (standard-id uint)) -> (response bool uint)
```
Sets a community standard's `active` flag to `false`. The standard record is retained for historical reference. Restricted to the contract owner and moderators.

#### `transfer-ownership`
```
(transfer-ownership (new-owner principal)) -> (response bool uint)
```
Transfers the contract owner role to `new-owner`. Restricted to the current contract owner. Takes effect immediately.

---

### Read-Only Functions

| Function | Parameters | Returns |
|---|---|---|
| `get-contract-info` | none | Tuple: initialized, owner, totals, counters |
| `get-staker` | `account: principal` | Optional staker record |
| `get-stake` | `account: principal` | Current staked amount (uint) |
| `get-balance` | `account: principal` | `mod-token` wallet balance |
| `get-total-supply` | none | Total `mod-token` supply |
| `get-proposal` | `proposal-id: uint` | Optional proposal record |
| `get-proposal-vote` | `proposal-id: uint`, `voter: principal` | Optional vote record |
| `get-report` | `report-id: uint` | Optional report record |
| `get-mod-action` | `action-id: uint` | Optional moderation action record |
| `get-user-status` | `account: principal` | Optional user status record |
| `get-appeal` | `appeal-id: uint` | Optional appeal record |
| `get-appeal-vote` | `appeal-id: uint`, `voter: principal` | Optional appeal vote record |
| `get-community-standard` | `standard-id: uint` | Optional community standard record |
| `is-moderator` | `account: principal` | Boolean moderator status |
| `would-proposal-pass` | `proposal-id: uint` | Boolean current pass result |
| `get-current-block` | none | Current Stacks block height |

---

## Deployment Guide

### Local Development (Devnet)

1. Start a local Clarinet devnet environment:

```bash
cd ModDAO_contract
clarinet devnet start
```

2. Open a second terminal and deploy to devnet:

```bash
clarinet deployments apply --devnet
```

3. Interact via the Clarinet console:

```bash
clarinet console
```

4. Initialize the contract from the deployer account (`ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM`):

```clarity
(contract-call? .ModDAO initialize
    u10000000
    (list
        'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
        'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    )
)
```

### Testnet Deployment

1. Configure `settings/Testnet.toml` with your testnet account mnemonic and STX address.

2. Request testnet STX from the [Stacks faucet](https://explorer.hiro.so/sandbox/faucet?chain=testnet).

3. Deploy using Clarinet:

```bash
clarinet deployments apply --testnet
```

4. Verify the deployment on the [Stacks Testnet Explorer](https://explorer.hiro.so/?chain=testnet).

5. Record the deployed contract address and call `initialize` from the deployer account.

### Mainnet Deployment

1. Configure `settings/Mainnet.toml` with your mainnet account credentials.

2. Ensure the deployer account holds sufficient STX to cover deployment and transaction fees.

3. Deploy:

```bash
clarinet deployments apply --mainnet
```

4. Verify on the [Stacks Mainnet Explorer](https://explorer.hiro.so).

5. Call `initialize` with your production token supply and initial moderator addresses.

**Important:** There is no upgrade mechanism in this contract version. Verify all logic thoroughly on devnet and testnet before mainnet deployment.

### Post-Deployment Checklist

- [ ] `initialize` has been called successfully
- [ ] Initial moderator addresses are confirmed
- [ ] `get-contract-info` returns expected values
- [ ] At least one test proposal has been created and finalized on testnet
- [ ] Appeals flow tested end-to-end on testnet
- [ ] Contract address communicated to front-end and integration teams

---

## Security Notes

**No Upgrade Path**
The contract does not implement a proxy or upgrade pattern. Once deployed, contract logic is immutable. Perform exhaustive testing on devnet and testnet before any mainnet deployment.

**Stake as the Access Control Layer**
Voting power and the ability to create proposals or reports are gated by staked token balance, not by identity or allowlisting. Any account that acquires a sufficient number of `mod-token` can participate in governance. Token distribution strategy directly determines the security and fairness of governance outcomes.

**Initialization is Irreversible**
The `initialize` function can only be called once. Calling it with incorrect parameters (wrong initial supply or wrong moderator addresses) requires redeployment of the contract.

**Slash Proposals Are One-Time**
Each slash proposal can only be executed once (`ERR-ALREADY-EXECUTED`). However, nothing prevents the DAO from creating a new slash proposal targeting the same principal. Moderators should ensure slash proposals are not raised frivolously.

**Appeal Self-Vote Prevention**
Appellants are explicitly prevented from voting on their own appeals (`ERR-NOT-AUTHORIZED`). This prevents a user from trivially overturning their own moderation action if they hold significant stake.

**Banned User Governance Exclusion**
Banned principals are blocked from staking, creating proposals, reporting content, voting on proposals, and voting on appeals. This prevents banned users from influencing the governance decisions that determine their own fate.

**Quorum Manipulation Risk**
The quorum calculation is based on `total-staked-supply` at the time `finalize-proposal` is called. Large coordinated unstaking events before finalization could lower the effective quorum threshold. Consider monitoring staking activity around active proposal end blocks.

**Token Custody**
Staked tokens are held in the contract's own principal (`as-contract tx-sender`). The contract has no external withdrawal mechanism beyond the `unstake` function called by the original staker, and the slash function. There is no admin drain function.

**Moderator Trust**
Moderators hold significant power: they can issue bans and mutes, resolve content reports, execute proposals, grant new moderators (via DAO vote), and execute slash actions. Moderator appointments should follow the formal `PROPOSAL-TYPE-MODERATOR` process to ensure community accountability.

**String Length Limits**
Content IDs are capped at 100 ASCII characters, descriptions at 300 characters, and proposal titles/descriptions at 100 and 500 characters respectively. Integrating applications must enforce these limits client-side before submitting transactions.

**Check Checker Analysis**
The Clarinet configuration enables the `check_checker` analysis pass. While `strict` mode is currently disabled, it is recommended to enable stricter analysis settings prior to mainnet deployment to surface any unchecked intermediary values.

---

## License

This project does not currently include a license file. Contact the repository maintainers for usage terms.
