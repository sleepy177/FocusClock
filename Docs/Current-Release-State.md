# FocusClock / 知序 — Current release state

Last verified: 2026-12-31, 19:00 (UTC+08:00). This short page is the current entry on `work/visual-native-repair`; verify the branch HEAD and new owner direction before further work. Historical cases in `Docs/PROJECT-CONTEXT.md` and other branches are not today's release state.

## Verified build #837 — unsigned device candidate

- Release source commit: [483aab0cf8aa](https://github.com/sleepy177/FocusClock/commit/483aab0cf8aa2a8e41c41479265347e65d03b585), parent of this docs-only record. It contains the previously verified #835 changes plus the owner-uploaded icon resources and one `project.yml` reference; no other application, privacy, Worker or interaction changes in the icon integration.
- [GitHub Actions run 52940306432](https://github.com/sleepy177/FocusClock/actions/runs/52940306432), prepare_models 163904581146 and build 163904690359 both succeeded, including native Foundation checks, offline dual CoreML, Metal, Xcode 27.2 device Release, unsigned packaging and upload.
- Sole artifact 18320043047, ZIP 139,914,410 bytes, SHA256 `f7a11fcbc39ff35a552eb4efc64a4a3a68a02ce5bb497dca46606fe9d11746a1`, matching GitHub. IPA 140,196,614 bytes, SHA256 `8056c4a21f76ea35b88fe899a08f99e381457611949adc86cc8cca6ffca14358`; outer and inner CRC passed, 70 IPA entries. iPhone/iPad icon and Assets.car present, app and Widget 1.0/build837, arm64 SDK iPhoneOS27.2/min17, unsigned, both nonempty FP32 BGE models and native Metal preserved, both privacy manifests nontracking and HealthKit read usage only. GitHub fallback expires 2027-01-14 09:42:58 UTC. Owner already received the saved candidate. No duplicate build or delivery.

### Previous #835 evidence — superseded by #837 for testing


- Release source commit: [e38a2380fc3a](https://github.com/sleepy177/FocusClock/commit/e38a2380fc3a8acf0eb6f8c87b610b06cd2f86cc), parent 4fec55ad03c3 (build #834). The documented source commit is the build identity, even when a later docs-only commit advances this branch.
- [GitHub Actions run 52600133753](https://github.com/sleepy177/FocusClock/actions/runs/52600133753), both actual jobs completed successfully: prepare_models 162763594128 and build 162764037136. All native macOS host preflight, Swift source parsing, Metal, Xcode 27.2 iPhoneOS Release build, package/upload steps succeeded. Strict source preflight: 143/143.
- Sole build artifact 18177999762; outer ZIP 136,118,212 bytes, SHA256 `2297480364b4fe0065371206df521e899379ab9f1fe2c03e8303da3f39cc0eb5`. Extracted `FocusClock.ipa`: 136,401,369 bytes, SHA256 `7b71f9b40c101a077d991ddbc2a5d09bc612849aa0fe7435fa7d729319ba3b2a`; both archive CRC checks passed. App/Widget marketing 1.0, build 835, ARM64 iPhoneOS27.2/minimum iOS17, unsigned, dual nonempty FP32 BGE weights, actual Metal and both privacy manifests.
- Includes only the three reviewed source changes: preserve ordinary timer digits in app switcher without altering other privacy-sensitive fields; iOS26+ native soft scroll-edge candidate on solid themes, preserving legacy/photo fallback and existing animation/keyboard ownership; pending date dismissal guard. Tested source merge and strict workflow; actual signed device visual behavior remains unverified.
- Dock: the two actual reference screenshots show roughly equal lateral margin and capsule size but a ~37–38 px higher bottom position in FocusClock. The native tab bar is not redrawn or offset in #835 or #837. Measure live safe areas, outer frame and public UITabBar geometry on physical device before choosing a minimal fix. Do not infer device-specific insets from pixel comparison.

## Next gate, not another build

1. Use the already-built #837 only for appropriate authorized signing and real-device verification: app switcher timer/restore, all four tabs, top/bottom blur on solid and photo backgrounds, day detail interactive return, Mori keyboard/parked composer and iPhone Duo/side/compact edges. Preserve native Liquid Glass, accepted animation and accessibility. No simulator, duplicate IPA or CI for docs-only updates.
2. Confirm real distribution separately: developer membership/team and compatible provisioning/signing; Widget/Live Activity and App Group; privacy disclosures and production Mori data retention/safety; public support/privacy policy, China storefront eligibility and App Store review. Passing CI or packaged privacy manifests does not establish acceptance, installation, consent or App Store readiness.
3. Work only on this branch when continuing this release track, coordinate writers and re-check exact HEAD. Never modify/merge `main`, older `work/mori-life-system`, other work/review branches or Worker deployment without separate authority. No paid actions, production deployment or public submission by this docs update.

Read `Docs/Interface-QA.md` for the specific UI task, `Docs/Release-Candidate-Plan.md` for actual release decisions, and `Docs/PROJECT-CONTEXT.md` only for detailed historical evidence. Use the current page for brief updates; append the history only when useful. The latest explicit owner direction and verified source remain authoritative.
