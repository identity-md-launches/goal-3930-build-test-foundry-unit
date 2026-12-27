# GuildCaspr12K conformance

**53 met, 1 not met** across 39 rules and 15 required views at `04f6f48`. Scope is [section 4 (Deliverable C)](https://pds.ein.place/drop/launch-20261223/game-board-scoring-hook-spec.md) and the binding Sepolia parameters. This evaluates the code and local script tests. It does not attest to a live deployment.

The Sepolia wiring meets the deployment brief. The public spec also calls for earned MasterScoreboardHook ranking. The mock qualifies any wallet posting a score, so that separate requirement fails even though the gate works. A PLC binding records a claim only. Buying and brokering mean ERC-721 transfers and approvals with settlement outside the collection.

Source links identify the implementation. Test links go to the assertions or the test that exercises the relevant path. For architectural exclusions the evidence is inspection of the contracts, deployment path and exported ABIs. The linked tests exercise related behavior and cannot alone prove an absence. The ETH rule covers accepting and pooling payments through the interface.

## Rules

| Rule | Source | Test | Status |
|---|---|---|---|
| Contracts only, Sepolia run guarded by chain ID 11155111 | [DeploySepolia.s.sol:16](../script/DeploySepolia.s.sol#L16), [23](../script/DeploySepolia.s.sol#L23) | [`test_RunRevertsOnAnotherChain`](../test/deploy/DeploySepolia.t.sol#L16)<br>[`test_DeployWiresHookAuthorityAndCollection`](../test/deploy/DeploySepolia.t.sol#L22) | met |
| Deploy a fresh mock and fix it and the specified authority immutably | [DeploySepolia.s.sol:13](../script/DeploySepolia.s.sol#L13), [24](../script/DeploySepolia.s.sol#L24), [GuildCaspr12K.sol:126](../src/GuildCaspr12K.sol#L126), [153](../src/GuildCaspr12K.sol#L153) | [`test_DeployWiresHookAuthorityAndCollection`](../test/deploy/DeploySepolia.t.sol#L22) | met |
| Standard EOA can mint and trade directly | [GuildCaspr12K.sol:184](../src/GuildCaspr12K.sol#L184), [453](../src/GuildCaspr12K.sol#L453) | [`test_UnlockedBadgeTradesFreely`](../test/unit/GuildCaspr12K.t.sol#L338) | met |
| ERC-721 identity CASPr Guild Badges / CASPR and metadata support | [GuildCaspr12K.sol:153](../src/GuildCaspr12K.sol#L153), [441](../src/GuildCaspr12K.sol#L441) | [`testIdentityConstantsAndInterfaces`](../test/mint/Mint.t.sol#L296) | met |
| ERC-721 approvals and safe transfers | [GuildCaspr12K.sol:21](../src/GuildCaspr12K.sol#L21), [453](../src/GuildCaspr12K.sol#L453) | [`testOperatorCanSafeTransferUntilRevoked`](../test/mint/Mint.t.sol#L357)<br>[`testInvalidReceiversRollBackAndOwnerCanStillTransfer`](../test/mint/Mint.t.sol#L375) | met |
| No ERC-20 (inspection) | [GuildCaspr12K.sol:21](../src/GuildCaspr12K.sol#L21), [DeploySepolia.s.sol:23](../script/DeploySepolia.s.sol#L23) | [`testIdentityConstantsAndInterfaces`](../test/mint/Mint.t.sol#L296) | met |
| No liquidity pool (inspection) | [DeploySepolia.s.sol:23](../script/DeploySepolia.s.sol#L23), [GuildCaspr12K.sol:164](../src/GuildCaspr12K.sol#L164) | [`test_DeployWiresHookAuthorityAndCollection`](../test/deploy/DeploySepolia.t.sol#L22) | met |
| No pooled ETH or payable entry point | [GuildCaspr12K.sol:164](../src/GuildCaspr12K.sol#L164), [SepoliaMockScoreboardHook.sol:21](../src/SepoliaMockScoreboardHook.sol#L21) | [`test_RevertWhen_SentEther`](../test/unit/GuildCaspr12K.t.sol#L154) | met |
| No admin override, owner, Safe or upgrade proxy (inspection) | [DeploySepolia.s.sol:23](../script/DeploySepolia.s.sol#L23), [GuildCaspr12K.sol:128](../src/GuildCaspr12K.sol#L128), [165](../src/GuildCaspr12K.sol#L165), [504](../src/GuildCaspr12K.sol#L504) | [`test_OnlyAuthorityMintsCohortZero`](../test/deploy/DeploySepolia.t.sol#L48)<br>[`test_RevertWhen_AuthorityLocksOrUnlocksAnImdBadge`](../test/lock/LockTransitions.t.sol#L184) | met |
| Four free mint paths, 3,000 each and 12,000 maximum | [GuildCaspr12K.sol:23](../src/GuildCaspr12K.sol#L23), [112](../src/GuildCaspr12K.sol#L112), [164](../src/GuildCaspr12K.sol#L164), [465](../src/GuildCaspr12K.sol#L465) | [`testAllCohortsReachCapAndRejectNextMint`](../test/mint/Mint.t.sol#L53) | met |
| 0 IMD_EXCLUSIVE restricted to authority | [GuildCaspr12K.sol:164](../src/GuildCaspr12K.sol#L164) | [`testOnlyAuthorityCanMintExclusiveToNonzeroRecipient`](../test/mint/Mint.t.sol#L143) | met |
| IMD self-dilutes across locked IMD only and never exceeds 2% | [GuildCaspr12K.sol:370](../src/GuildCaspr12K.sol#L370) | [`test_EveryImdBadgeLockedAtTheCap`](../test/lock/LockWeights.t.sol#L151)<br>[`testFuzz_BucketSumsStayBounded`](../test/lock/LockWeights.t.sol#L172) | met |
| 1 PROOF_HOUSE open mint and transferable collectable | [GuildCaspr12K.sol:170](../src/GuildCaspr12K.sol#L170), [453](../src/GuildCaspr12K.sol#L453) | [`test_MintProofHouseIsOpenAndRepeatable`](../test/unit/GuildCaspr12K.t.sol#L192)<br>[`test_UnlockedBadgeTradesOnEveryPath`](../test/lock/LockTransfers.t.sol#L79) | met |
| 2 GAME_LEADERS requires current caller qualification through the immutable hook | [GuildCaspr12K.sol:175](../src/GuildCaspr12K.sol#L175) | [`testQualificationUsesCurrentCallerAtMint`](../test/mint/Mint.t.sol#L179)<br>[`test_DeployedMockQualifiesCohortTwoMint`](../test/deploy/DeploySepolia.t.sol#L33) | met |
| Strict MasterScoreboardHook top-scorer qualification. The required Sepolia mock accepts even zero. | [DeploySepolia.s.sol:24](../script/DeploySepolia.s.sol#L24), [SepoliaMockScoreboardHook.sol:21](../src/SepoliaMockScoreboardHook.sol#L21), [GuildCaspr12K.sol:177](../src/GuildCaspr12K.sol#L177) | [`test_ZeroScoreQualifies`](../test/unit/SepoliaMockScoreboardHook.t.sol#L34)<br>[`test_DeployedMockQualifiesCohortTwoMint`](../test/deploy/DeploySepolia.t.sol#L33) | not met |
| 3 ATPROTO_BRIDGE opt-in PLC DID at mint | [GuildCaspr12K.sol:184](../src/GuildCaspr12K.sol#L184), [513](../src/GuildCaspr12K.sol#L513) | [`test_MintAtprotoBridge`](../test/unit/GuildCaspr12K.t.sol#L237)<br>[`testInvalidShapeRejectedByMintAndBindWithoutStateChange`](../test/mint/Mint.t.sol#L207) | met |
| Cohorts 1, 2 and 3 share 98% across their combined locked count | [GuildCaspr12K.sol:373](../src/GuildCaspr12K.sol#L373) | [`test_CoreBucketIsSharedAcrossCohortsOneToThree`](../test/lock/LockWeights.t.sol#L94)<br>[`test_ManyLockedCoreBadgesSumToAtMostNinetyEightPercent`](../test/lock/LockWeights.t.sol#L132) | met |
| Default UNLOCKED and freely tradable | [GuildCaspr12K.sol:31](../src/GuildCaspr12K.sol#L31), [465](../src/GuildCaspr12K.sol#L465), [453](../src/GuildCaspr12K.sol#L453) | [`test_NewBadgeOfEveryCohortIsUnlocked`](../test/lock/LockTransitions.t.sol#L34)<br>[`test_UnlockedBadgeTradesOnEveryPath`](../test/lock/LockTransfers.t.sol#L79) | met |
| Zero active weight when unlocked | [GuildCaspr12K.sol:369](../src/GuildCaspr12K.sol#L369) | [`test_UnlockedWeighsZeroWhateverElseIsLocked`](../test/lock/LockWeights.t.sol#L32) | met |
| ERC-5192 interface and lock transition events | [GuildCaspr12K.sol:441](../src/GuildCaspr12K.sol#L441), [491](../src/GuildCaspr12K.sol#L491), [500](../src/GuildCaspr12K.sol#L500) | [`testIdentityConstantsAndInterfaces`](../test/mint/Mint.t.sol#L296)<br>[`test_LockAndUnlockEmitExactlyTwoLogs`](../test/lock/LockTransitions.t.sol#L83) | met |
| Owner opts into HOLDER_BADGE via `lockAsBadge` and activates weight | [GuildCaspr12K.sol:217](../src/GuildCaspr12K.sol#L217), [484](../src/GuildCaspr12K.sol#L484), [366](../src/GuildCaspr12K.sol#L366) | [`test_LockAsBadgeThenUnlockEveryCohort`](../test/lock/LockTransitions.t.sol#L59)<br>[`test_ActiveWeightWad`](../test/unit/GuildCaspr12K.t.sol#L511) | met |
| Both locks block ordinary transfers | [GuildCaspr12K.sol:454](../src/GuildCaspr12K.sol#L454) | [`test_HolderBadgeRefusesEveryTransfer`](../test/lock/LockTransfers.t.sol#L56)<br>[`test_ExternalLockRefusesEveryTransfer`](../test/lock/LockTransfers.t.sol#L68) | met |
| Holder can call `unlockFromBadge` anytime without fee or gate | [GuildCaspr12K.sol:222](../src/GuildCaspr12K.sol#L222), [495](../src/GuildCaspr12K.sol#L495) | [`test_UnlockFromBadgeIsFreeAtAnyTime`](../test/lock/LockTransitions.t.sol#L99) | met |
| Optional `lockToExternalBadge` sets EXTERNAL_LOCKED with weight | [GuildCaspr12K.sol:231](../src/GuildCaspr12K.sol#L231), [484](../src/GuildCaspr12K.sol#L484) | [`test_LockToExternalBadgeThenUnlock`](../test/lock/LockTransitions.t.sol#L242)<br>[`test_ExternalLockCarriesWeightToo`](../test/lock/LockWeights.t.sol#L61) | met |
| External unlock requires anchor `canUnlock(collection,id,caller)` | [GuildCaspr12K.sol:238](../src/GuildCaspr12K.sol#L238) | [`test_AnchorIsAskedWithCollectionTokenAndCaller`](../test/lock/LockTransitions.t.sol#L268)<br>[`test_RevertWhen_ExternalUnlockWhileAnchorSaysNo`](../test/lock/LockTransitions.t.sol#L296) | met |
| Wallet sets three guardians via `setGuardians(address[3])` | [GuildCaspr12K.sol:253](../src/GuildCaspr12K.sol#L253) | [`test_SetGuardians_StoresThemRaisesEpochAndEmits`](../test/recovery/Recovery.t.sol#L141) | met |
| `initiateOrApproveRecovery` requires two of three for the same destination | [GuildCaspr12K.sol:118](../src/GuildCaspr12K.sol#L118), [269](../src/GuildCaspr12K.sol#L269), [287](../src/GuildCaspr12K.sol#L287) | [`test_QuorumOfAnyTwoGuardians`](../test/recovery/Recovery.t.sol#L332)<br>[`test_TwoGuardiansNamingDifferentWalletsIsNoQuorum`](../test/recovery/Recovery.t.sol#L307) | met |
| Two days from quorum before execution | [GuildCaspr12K.sol:120](../src/GuildCaspr12K.sol#L120), [288](../src/GuildCaspr12K.sol#L288), [318](../src/GuildCaspr12K.sol#L318) | [`test_Timelock_OneSecondShortReverts_AtTwoDaysExecutes`](../test/recovery/Recovery.t.sol#L386) | met |
| Wallet can stop recovery via `cancelRecovery` | [GuildCaspr12K.sol:300](../src/GuildCaspr12K.sol#L300) | [`test_Cancel_BeforeQuorumVoidsApprovals`](../test/recovery/Recovery.t.sol#L419)<br>[`test_Cancel_AfterReadyButBeforeExecute`](../test/recovery/Recovery.t.sol#L461) | met |
| Monotonic epoch invalidates prior votes | [GuildCaspr12K.sol:141](../src/GuildCaspr12K.sol#L141), [261](../src/GuildCaspr12K.sol#L261), [308](../src/GuildCaspr12K.sol#L308), [321](../src/GuildCaspr12K.sol#L321) | [`test_Epoch_RisesByOneOnEachVoidingStepAndNeverFalls`](../test/recovery/Recovery.t.sol#L507)<br>[`test_Epoch_OlderApprovalsVoidAfterItRises`](../test/recovery/Recovery.t.sol#L543) | met |
| `executeBadgeRecovery` preserves locks, counts and weights | [GuildCaspr12K.sol:314](../src/GuildCaspr12K.sol#L314) | [`test_Execute_MovesEveryLockStateAndKeepsLocksCountsAndWeights`](../test/recovery/Recovery.t.sol#L622) | met |
| Owner can change a bridge binding via `bindAtDid` | [GuildCaspr12K.sol:194](../src/GuildCaspr12K.sol#L194), [475](../src/GuildCaspr12K.sol#L475) | [`testOnlyCurrentOwnerMayRebindEvenWithApproval`](../test/mint/Mint.t.sol#L260)<br>[`testDidUniqueAcrossWalletsAndRebindFreesOldDid`](../test/mint/Mint.t.sol#L236) | met |
| Sworn tile label via `setSwornTileLabel` | [GuildCaspr12K.sol:205](../src/GuildCaspr12K.sol#L205) | [`test_SetLabelUnlockedAndInEveryLockState`](../test/lock/LockLabelsAvatar.t.sol#L42) | met |
| Deterministic avatar from ordered IDs, faces and labels | [GuildCaspr12K.sol:393](../src/GuildCaspr12K.sol#L393) | [`test_StackedAvatarHash`](../test/unit/GuildCaspr12K.t.sol#L751)<br>[`test_SameListSameHash`](../test/lock/LockLabelsAvatar.t.sol#L125) | met |
| Nine named faces in order from Gamma to Psi | [GuildCaspr12K.sol:522](../src/GuildCaspr12K.sol#L522), [CasprFaces.sol:78](../src/lib/CasprFaces.sol#L78) | [`test_FaceNamesAreInOrder`](../test/unit/CasprFaces.t.sol#L53)<br>[`test_FacesComeInTurnAcrossCohorts`](../test/unit/GuildCaspr12K.t.sol#L744) | met |
| Exactly one hexagon with exact fixture vertices | [CasprFaces.sol:92](../src/lib/CasprFaces.sol#L92), [110](../src/lib/CasprFaces.sol#L110), [128](../src/lib/CasprFaces.sol#L128) | [`test_AllCoordinatesEqualTheFixture`](../test/unit/CasprFaces.t.sol#L60)<br>[`test_SvgIsOneHexagonCarryingItsExactTuples`](../test/unit/CasprFaces.t.sol#L101) | met |
| On-chain JSON and SVG in `tokenURI` across states | [GuildCaspr12K.sol:424](../src/GuildCaspr12K.sol#L424), [CasprFaces.sol:110](../src/lib/CasprFaces.sol#L110) | [`test_EveryFaceAndCohort_Unlocked`](../test/uri/TokenURI.t.sol#L262)<br>[`test_EveryFaceAndCohort_HolderBadge`](../test/uri/TokenURI.t.sol#L269)<br>[`test_EveryFaceAndCohort_ExternalLocked`](../test/uri/TokenURI.t.sol#L277) | met |
| ERC-4906 interface and metadata notifications | [GuildCaspr12K.sol:441](../src/GuildCaspr12K.sol#L441), [201](../src/GuildCaspr12K.sol#L201), [209](../src/GuildCaspr12K.sol#L209), [460](../src/GuildCaspr12K.sol#L460), [492](../src/GuildCaspr12K.sol#L492), [501](../src/GuildCaspr12K.sol#L501) | [`testIdentityConstantsAndInterfaces`](../test/mint/Mint.t.sol#L296)<br>[`test_MetadataUpdateOnEachChangeShown`](../test/uri/TokenURI.t.sol#L386)<br>[`test_POW2_Fixed_TransferEndsTheBindingAndFreesTheDid`](../test/regress/PowersRegress.t.sol#L172) | met |
| `tokenURI` below 16,770,000 gas per face | [GuildCaspr12K.sol:424](../src/GuildCaspr12K.sol#L424) | [`test_EachFaceUnderTheGasBound`](../test/uri/TokenURI.t.sol#L480) | met |

## Required read-only ABI

[GuildCaspr12K ABI](abi/GuildCaspr12K.json) uses `uint8` for Cohort and LockState. Face indices 0–8 follow the order in the gas table.

| View | Source | Test | Status |
|---|---|---|---|
| `COHORT_CAP()` | [GuildCaspr12K.sol:112](../src/GuildCaspr12K.sol#L112) | [`test_BucketConstants`](../test/lock/LockWeights.t.sol#L25) | met |
| `IMD_BUCKET_BPS()` | [GuildCaspr12K.sol:114](../src/GuildCaspr12K.sol#L114) | [`test_BucketConstants`](../test/lock/LockWeights.t.sol#L25) | met |
| `CORE_BUCKET_BPS()` | [GuildCaspr12K.sol:116](../src/GuildCaspr12K.sol#L116) | [`test_BucketConstants`](../test/lock/LockWeights.t.sol#L25) | met |
| `totalSupply()` | [GuildCaspr12K.sol:131](../src/GuildCaspr12K.sol#L131) | [`testAllCohortsReachCapAndRejectNextMint`](../test/mint/Mint.t.sol#L53) | met |
| `cohortMinted(Cohort)` | [GuildCaspr12K.sol:133](../src/GuildCaspr12K.sol#L133) | [`testAllCohortsReachCapAndRejectNextMint`](../test/mint/Mint.t.sol#L53) | met |
| `cohortLockedCount(Cohort)` | [GuildCaspr12K.sol:135](../src/GuildCaspr12K.sol#L135) | [`test_LockUnlockCyclesKeepCountsExact`](../test/lock/LockTransitions.t.sol#L114) | met |
| `ownerOf(uint256)` | [ERC721.sol:61](../lib/openzeppelin-contracts/contracts/token/ERC721/ERC721.sol#L61) | [`testApprovalAppliesToOneTokenAndClearsOnTransfer`](../test/mint/Mint.t.sol#L326) | met |
| `cohortOf(uint256)` | [GuildCaspr12K.sol:336](../src/GuildCaspr12K.sol#L336) | [`testCohortAndFaceFollowMixedMintOrder`](../test/mint/Mint.t.sol#L104) | met |
| `casprFaceOf(uint256)` | [GuildCaspr12K.sol:342](../src/GuildCaspr12K.sol#L342) | [`testAllCohortsReachCapAndRejectNextMint`](../test/mint/Mint.t.sol#L53) | met |
| `lockStateOf(uint256)` | [GuildCaspr12K.sol:348](../src/GuildCaspr12K.sol#L348) | [`test_LockStateIsPerBadge`](../test/lock/LockTransitions.t.sol#L513) | met |
| `locked(uint256)` | [GuildCaspr12K.sol:354](../src/GuildCaspr12K.sol#L354) | [`test_LockAsBadgeThenUnlockEveryCohort`](../test/lock/LockTransitions.t.sol#L59) | met |
| `activeWeightWad(uint256)` | [GuildCaspr12K.sol:366](../src/GuildCaspr12K.sol#L366) | [`test_ActiveWeightWad`](../test/unit/GuildCaspr12K.t.sol#L511) | met |
| `atDidOf(uint256)` | [GuildCaspr12K.sol:380](../src/GuildCaspr12K.sol#L380) | [`test_POW2_Fixed_TransferEndsTheBindingAndFreesTheDid`](../test/regress/PowersRegress.t.sol#L172) | met |
| `tileLabelOf(uint256)` | [GuildCaspr12K.sol:386](../src/GuildCaspr12K.sol#L386) | [`test_SetLabelUnlockedAndInEveryLockState`](../test/lock/LockLabelsAvatar.t.sol#L42) | met |
| `stackedAvatarHash(uint256[])` | [GuildCaspr12K.sol:393](../src/GuildCaspr12K.sol#L393) | [`test_StackedAvatarHash`](../test/unit/GuildCaspr12K.t.sol#L751) | met |

## Measured tokenURI gas

Run `forge test --match-test test_EachFaceUnderTheGasBound -vvvv` with Forge 1.9.0, solc 0.8.26 and the repository defaults. These are the bracketed gas amounts for each `GuildCaspr12K::tokenURI` static call in the trace, excluding caller overhead. The [test](../test/uri/TokenURI.t.sol#L480) separately checks the caller's gas delta against the strict **< 16,770,000** limit.

| Face | Plain IMD | Bridge with DID | Bridge with DID, full label and external lock |
|---|---:|---:|---:|
| 0 Gamma | 189,600 | 196,715 | 217,392 |
| 1 Delta | 189,811 | 196,925 | 217,602 |
| 2 Theta | 190,368 | 197,478 | 217,955 |
| 3 Lambda | 190,036 | 197,150 | 217,621 |
| 4 Xi | 189,754 | 196,869 | 217,547 |
| 5 Pi | 189,454 | 196,574 | 217,003 |
| 6 Sigma | 191,145 | 198,260 | 218,708 |
| 7 Phi | 189,498 | 196,612 | 217,283 |
| 8 Psi | 189,553 | 196,667 | 217,339 |

All 27 samples passed. The largest observed call was **218,708** gas (Sigma), 16,551,292 below the limit. The test reads IDs 28–36 before and after setting the label to all ones and locking, then IDs 1–9. Accesses may be warm within the same test. These measurements describe those calls and compiler settings, not a worst-case guarantee.
