# AI Game Jam 2027

*A solo experiment in the future of game development*

**Can one person use OpenAI’s tools to build a competitive game jam entry from scratch?**

Joe ([@Runaway-joe](https://github.com/Runaway-joe)) is the sole human developer. He sets the creative direction, evaluates the work and makes the final decisions. The target is the 2027 Asmongold AI Game Jam. The planned engine is Godot.

Joe wants to see how far ChatGPT and Codex can take a task from an idea to a working result. Their intended roles include research, design discussion, programming, testing, troubleshooting and documentation. This journal records which tasks they actually complete, where Joe steps in and what happens when the tools get something wrong.

## Play the movement prototype · v0.1

Open [game/project.godot](game/project.godot) in Godot 4.8 Standard and press **F5**. The court, dummy and articulated body use engine primitives. No asset downloads are needed.

Move with **WASD** relative to the camera. Orbit with the mouse. Hold **RMB** to look at the point under the reticle. There is no automatic enemy lock. Hold **Alt** for deliberate footing and **Shift** to intensify movement.

| Hold with WASD | Normal | With Shift |
| --- | --- | --- |
| Neither | Free movement | Sprint |
| Alt | Deliberate steps | Charge, building speed and losing steering authority |
| RMB | Focused movement with an over-the-shoulder retreat | Swift movement facing the focal point |
| RMB + Alt | Engaged strafing and backpedaling | One directional burst, then quick engaged steps |

**R** resets the player. **Esc** releases the mouse and stops movement. Click to resume. The display shows the mode, held modifiers, speed in metres per second, a speed bar and burst recovery. Release and reapply a modifier after recovery to burst again.

**First comparison.** Start with the dummy centered and walk backward with S. Add RMB, then Alt. Watch the head, shoulders and hips. Reset, hold Alt + W, then add Shift and try to turn before reaching the boundary.

[Movement settings](game/motion.gd) · [Camera and player](game/player.gd) · [Body animation](game/body.gd) · [Automated checks](game/tests/movement.gd)

## How to read this experiment

A playable submission and its competition result will tell us how this entry fared. The development record will help answer a different question. Which parts of making the game could Joe delegate, and how much work did it take to direct, check and correct the AI?

**Rule 1.** Joe must explicitly approve each change with “agree go” or a clear equivalent. Discussion and recommendations alone do not authorize changes.

AI drafts the journal under Joe’s direction. Entries distinguish proposals from completed work and link to evidence where available. Later corrections will be dated. Private contact details, credentials and authentication codes are excluded.

[Development journal](#development-journal) · [Commit history](https://github.com/Runaway-joe/ai-game-jam-2027/commits/main/)

## Development journal

### Before January 1, 2027 · Retrospective

*Reconstructed on January 1 from the project conversation. These notes and the setup account below summarize earlier events. They were written after the fact.*

**Deciding to enter.** Joe wanted to find out whether he could make a competitive entry as a solo developer using OpenAI tools. The deadline also offered a reason to take a project all the way through testing and release.

**What existed beforehand.** Joe had experimented with a medieval character walking around on screen. ChatGPT had supplied the placeholder name “Marchfall” and later described the experiment as a more developed project than Joe reported. Joe corrected that account. The plan is to start fresh. No code, scenes or assets from that experiment were imported into this repository.

**Production proposal.** Joe proposed spending the first 14 days getting the mechanics right and the next 14 on polish. ChatGPT suggested a concrete halfway test. Can someone play from beginning to end and enjoy it with placeholder art? The second half would also need time for outside testing, fixes, a trailer and submission. This was a proposed schedule, with no game design selected.

**Audience research.** Joe asked what might appeal to community voters. ChatGPT suggested that visible progression and memorable consequences could work well on video. That was a hypothesis based on indirect audience signals. We have no evidence yet that it predicts how voters will choose.

### January 1, 2027 · Setup retrospective

**Rules and uncertainty.** Joe established Rule 1 and asked ChatGPT to check eligibility, registration and submission requirements. ChatGPT reported a January 28 deadline at 11:59 p.m. Central and gave firm answers about Twitch linking and when development could begin. It could not inspect the complete official terms. Those answers were too confident. The application deadline, any advance registration requirement, account rules and submission limits still need verification against the [organizer’s rules](https://joinaigamejam.com/#/rules). This journal is not an official rules reference.

**Account setup.** Joe reported an existing Discord, YouTube and GitHub presence and supplied his Twitch account details. When itch.io rejected the email for a new account, Joe requested a password reset. Recovery and competition registration remained unconfirmed at the time of writing.

**First delegation test.** Joe wanted the AI to create the public repository while he learned by watching. ChatGPT initially offered to do this through the GitHub integration before checking its capabilities. The integration could edit existing repositories but lacked a creation action. ChatGPT suggested manual creation. Joe declined that route because delegating the work was part of the experiment.

**Where Joe had to intervene.** After difficulty locating Work mode on desktop, Joe reached a session with Cloud Browser access. Joe handled sign-in and device verification. GitHub Mobile was unavailable, so the assistant selected email verification. The first secure prompt was confusing and was dismissed. Joe requested a retry. The second attempt reached the repository form even though the authentication tool reported a submission failure. The assistant checked the live GitHub page before continuing.

**Verified result.** With Joe’s approval, the assistant configured and created the public repository through GitHub’s web interface. The [initial commit](https://github.com/Runaway-joe/ai-game-jam-2027/commit/97bd0dd9bceaee1586412c8b9051eb1639e2408c) established the README and Godot `.gitignore` on `main`. Joe chose to leave the repository without a license for now. He did not have to configure the repository manually.

### January 1, 2027 · Starting the public journal

Joe asked for the README to track the entire experience, including the setup difficulties. He clarified that the experiment is about one person producing a competitive entry with OpenAI’s help. ChatGPT proposed the introduction and retrospective, Joe approved publication, and the assistant drafted this entry using the conversation and checked the initial commit on GitHub.

**Current baseline.** The repository is public. There is no game code, playable build or submitted entry yet. The first completed task demonstrates AI-assisted repository setup. Whether that translates into a competitive game remains an open question.

### January 1, 2027 · First playable movement prototype

**Design discussion, recorded retrospectively.** Joe asked whether discovering interactions could sustain curiosity in a linear 3D game. He proposed a humanoid protagonist who recognizes available materials automatically. A novice might stumble into an interaction. An experienced player could recreate it through positioning. The suggested disciplines were stone, wood, air, water, ice, fire, death and blood. These remain ideas for later tests.

**What Joe chose to test first.** Can a player feel the difference between looking at a target and physically engaging it? Joe separated attention (RMB), footing (Alt) and intensity (Shift). He proposed testing those combinations with a body, a wall and a dummy before adding combat. He cloned the repository locally, confirmed his Godot version and authorized implementation.

**What Codex built.** The first playable includes the eight movement modes, an orbit camera with obstacle clearance, an articulated placeholder body, a gridded court, collision surfaces and live movement diagnostics. The initial tuning uses 5 m/s walking, 8 m/s sprinting and a charge that starts at 2.2 m/s and builds toward 12 m/s. The first evasion test uses a 0.17-second directional burst with 0.32 seconds of recovery. These are trial values. Conditional rolls, spins, jumping, attacks and elemental effects are outside this version.

**Verification and setbacks.** A direct Git clone in the workspace failed certificate validation. Codex read the repository through the GitHub integration and built the new project separately. It ran Godot 4.8 Stable on Linux, inspected a software-rendered view and reduced the lighting to restore grid contrast. One orientation assertion compared angles a full turn apart. Later, simulated controls sometimes passed through the input buffer after the test had sampled them. Codex corrected the angle comparison and flushed simulated events before sampling. All 30 checks then passed on three consecutive runs, covering movement, input combinations, facing, collision and camera clearance. To repeat, run `godot --headless --script tests/movement.gd` from the game directory.

**Still untested.** Joe's Windows playtest is pending. Do the focused retreat and engaged backpedal feel distinct? Does charging leave enough room to steer? Can a player trigger a single evade reliably? Automated checks cannot answer those questions.
