# CASPr Guild Badges: foundation

The Foundry trunk for `GuildCaspr12K`, a 12,000-supply ERC-721 badge contract for Sepolia
(chain id 11155111). The token contract and its deploy script are not here yet.

## Layout

| Path | What it is |
|---|---|
| `src/lib/CasprFaces.sol` | The nine exact CASPr hexagons and their SVG drawing (pure, internal) |
| `src/SepoliaMockScoreboardHook.sol` | Testnet scoreboard: any wallet posts a score and qualifies itself |
| `src/interfaces/` | `IERC5192`, `IERC4906`, `IScoreboardHook`, `IExternalBadgeAnchor` |
| `test/unit/` | Unit and fuzz tests |
| `test/fixtures/CASPr.shape.json` | Source geometry, unchanged |
| `lib/` | Vendored dependencies, plain files, no submodules |

`CASPr.shape.json` comes from <https://pds.ein.place/drop/monotile-scaffold/assets/CASPr.shape.json>,
sha256 `39255b810b98a6aeeefaf98e51615009606ddd8eaf4fb006da6aa4370b0d38c6`. The tests check that hash.

## Commands

```sh
forge build
forge test
forge test --match-test test_LogSvgGasPerFace -vv   # svg() gas per face
forge build --sizes                                 # contract sizes against EIP-170
forge fmt --check src test
```

Everything runs offline. Forge uses the newest installed solc that satisfies the pragmas, 0.8.24 or
later, and never downloads one. The compiler version changes the bytecode, so record the one used for
a deployment and pass the same one to verification.

## Faces

Faces are indexed 0..8: Gamma, Delta, Theta, Lambda, Xi, Pi, Sigma, Phi, Psi. Each vertex is an exact
integer tuple `(a, b, c, d)` over `(1, xi, sqrt15, xi*sqrt15)`, with `xi` the unit complex number at
pi/3. Only the drawing is rounded: 1 lattice unit is 1000 SVG units, y is flipped for SVG, and each
coordinate goes to the nearest integer, ties away from zero. Each SVG carries its exact tuples in the
polygon's `data-tuples` attribute.

## Writing tests under via_ir

`via_ir` is on, and the optimizer may treat `block.timestamp` as constant within a function. After
`vm.warp`, read the time with `vm.getBlockTimestamp()`:

```solidity
vm.warp(vm.getBlockTimestamp() + 2 days);
```

## Vendored releases

| Library | Tag | Commit | Copied |
|---|---|---|---|
| [forge-std](https://github.com/foundry-rs/forge-std) | v1.18.0 | `429be6ed31a005436cf769b5919680a53d3cefac` | `src/`, both licences, `package.json` |
| [openzeppelin-contracts](https://github.com/OpenZeppelin/openzeppelin-contracts) | v5.7.0 | `cab19933c33c2ad1d4c7a84864a3601dddfd16f3` | `contracts/`, `LICENSE` |
