# What changed

Quick notes on the completed `Token.sol`.

**Behavior:** Wrapped-ETH style mint/burn, normal ERC-20 transfers and allowances. Dividends: send ETH via `recordDividend`; each current holder gets a share proportional to their balance. Pending dividends belong to the **address** that held at payout time, even if they later transfer or burn tokens.

**Holders:** Only non-zero balances are tracked in a list so dividends do not scan every address. Add/remove uses swap-and-pop to keep it cheap.

**Tests:** `test/token.test.js` passes under Hardhat.