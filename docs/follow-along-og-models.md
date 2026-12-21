# Follow along: install and run an OG country model with an AI assistant

You will install the OG model tools, then ask an AI assistant to install a country model
(the Philippines, OG-PHL, or Ethiopia, OG-ETH), run its baseline, run a policy scenario and
explain the results. Nothing needs to be set up beforehand, and no administrator rights are needed.

**You need:** a Windows 10/11 laptop or a Mac, an internet connection, about 3 GB of free
space, and the assistant (Codex) already installed and signed in. Keep the laptop plugged in:
a model run uses all of its processor for several minutes.

---

## 1. Open a terminal

- **Windows:** press the Windows key, type `PowerShell`, press Enter.
- **Mac:** press Cmd+Space, type `Terminal`, press Enter.

## 2. Paste one line and press Enter

**Windows:**

```powershell
irm https://raw.githubusercontent.com/EAPD-DRB/Model-tools/main/scripts/get.ps1 | iex
```

**Mac:**

```bash
curl -fsSL https://raw.githubusercontent.com/EAPD-DRB/Model-tools/main/scripts/get.sh | sh
```

You will see one line per part, each ending in `found`, `installed`, `downloaded` or `ready`:

```
  git ................................................. found
  Model-tools ......................................... downloaded (~/Model-tools)
  OG skills for Codex and Claude Code ................. installed
  Work folder ......................................... ready (~/og-work)
```

Anything you need to do is marked **`>>> YOUR TURN <<<`**:

- **"Work folder?"** Press Enter. Your models and scenarios go in `og-work` in your home folder.
- **Mac only, if git is missing:** a window opens, "Install Command Line Developer Tools".
  Click **Install**, then **Agree**. It takes 5 to 15 minutes, and the line carries on by itself.

It ends with `Ready.` (usually under a minute, longer if git had to be installed).

## 3. Open the work folder in Codex

Open the Codex app, open the folder `og-work` in your home folder (Windows:
`C:\Users\<you>\og-work`), and start a new chat there.

## 4. Ask the assistant, in plain words

Type each request and press Enter. Wait for one to finish before the next. The assistant
says what it will do and how long it takes; when it asks for your permission to go ahead or to
download something, read it and approve.

1. **Install a model**

   > Install OG-PHL.

   A few minutes: it downloads the model and builds its own Python environment. Nothing else on
   your computer is changed.

2. **Run the baseline**

   > Run the OG-PHL baseline.

   It checks the set-up first, then solves. About 10 to 20 minutes on a laptop.

3. **Run a scenario**

   > Make a scenario that raises the corporate income tax rate by 5 percentage points, and run it.

   It writes a scenario script into its own folder, `runs/OG-PHL/<scenario>/`, and runs it.
   The results land in the same folder.

4. **See and understand the results**

   > Compare the scenario with the baseline: GDP, consumption, investment, wages and government
   > revenue, as a table and a chart, and explain in plain terms why they move.

For Ethiopia, ask the same with `OG-ETH`.

---

## Where things are

| Folder | What is in it |
|---|---|
| `og-work/OG-PHL/`, `og-work/OG-ETH/` | the models, each with its own environment. The assistant installs and updates them; you don't edit them |
| `og-work/runs/OG-PHL/<scenario>/` | your work: each scenario's script, its results and `run_info.json` (which model version made them) |
| `~/Model-tools` | the skills' source |
| `~/.agents/skills`, `~/.claude/skills` | the skills, where Codex and Claude Code read them |

## If something goes wrong

- **Paste the same line from step 2 again.** It is safe: it skips what is done, repairs what is
  missing and updates the skills. Your models and scenarios are not touched.
- **"GitHub is busy":** too many downloads from one network in the last hour (Windows). Try again
  later.
- **Mac: the developer tools window was closed:** paste the line again and click Install.
- **The assistant says a model run cannot start:** ask it why. It runs a check before every run
  and names what is wrong.

## Removing everything

Delete the work folder (`og-work`), the `Model-tools` folder in your home folder, and the five
`og-*` folders in `~/.agents/skills` and `~/.claude/skills`. On Windows, git was installed for
you only, in `%LOCALAPPDATA%\Programs\MinGit`.
