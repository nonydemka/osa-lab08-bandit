# Lab 8 -- Bandit 0-12, and your first bash script

> **Status: done (13.12.2026)** -- levels 0-12 played, the script run for real on level 5,
> refusal and ShellCheck evidence in `evidence/`.
> **No passwords in this file or anywhere in the repo** -- an academic integrity
> matter. Each row is the command and one sentence of reasoning.

Pair: <Surname> / <Partner>  Driver first half: <Surname>
Machine: host laptop (Git Bash) -> `bandit.labs.overthewire.org:2220`
Date: 12.12.2026 -- 13.12.2026

## Levels

| Level | Command that got me the password | Reasoning (one sentence) |
|---|---|---|
| 0 -> 1 | `ls -la`, then `cat readme` | The password sits in an ordinary file in the home folder; `ls -la` shows `readme` is readable by group bandit0 and `cat` prints it. |
| 1 -> 2 | `cat ./-` | A lone `-` means "read standard input" to `cat` (so `cat -` just waits for the keyboard); the path `./-` turns it into a plain file name in this folder. |
| 2 -> 3 | `ls -la`, then `cat "./--spaces in this filename--"` | Without quotes the shell splits the name at every space into several arguments, and `./` stops the leading `--` from being read as an option. |
| 3 -> 4 | `ls -la inhere`, then `cat inhere/...Hiding-From-You` | Plain `ls inhere` printed nothing: the name starts with a dot, and dot-files stay hidden until `-a` is added. |
| 4 -> 5 | `file ./inhere/*`, then `cat ./inhere/-file07` | All ten files are 33 bytes, so size tells nothing; `file` looks at the content and only `-file07` is `ASCII text`, the rest are `data` (`./` again because the names start with `-`). |
| 5 -> 6 | `find inhere -type f -size 1033c ! -executable`, then `cat inhere/maybehere07/.file2` | Instead of opening every `maybehere*` folder, `find` tests all three conditions from the task at once (regular file, exactly 1033 bytes -- `c` means bytes -- not executable) and returns a single, hidden file. |
| 6 -> 7 | `find / -user bandit7 -group bandit6 -size 33c 2>/dev/null`, then `cat` the one path it prints | The file is somewhere on the server, so the search starts at `/` with the three conditions from the task; `2>/dev/null` throws away the flood of `Permission denied` errors (stream 2) so only the result is left. |
| 7 -> 8 | `grep millionth data.txt` | The file is far too long to read with `cat`; `grep` prints only the line containing `millionth`, and the password is on that line after the word. |
| 8 -> 9 | `sort data.txt \| uniq -u` | `uniq -u` keeps lines that have no duplicate, but it only compares neighbouring lines, so `sort` first puts equal lines together -- exactly one line is left, the password. |
| 9 -> 10 | `strings data.txt \| grep ==` | `file` calls `data.txt` binary (`data`), so a plain `grep` only says "binary file matches"; `strings` pulls out the readable runs and `grep ==` keeps those with the `==` marker -- the password is on the last one. |
| 10 -> 11 | `base64 -d data.txt` | The file is one line of letters, digits and a trailing `=`, the look of base64; `-d` decodes it back into the sentence that holds the password. |
| 11 -> 12 | `cat data.txt \| tr 'A-Za-z' 'N-ZA-Mn-za-m'` | The text looks like English but means nothing: every letter is shifted by 13 (ROT13); `tr` maps each letter to the one 13 places on, and since the alphabet has 26 letters the same shift undoes itself. |
| 12 -> 13 | `cd $(mktemp -d)`, `cp ~/data.txt .`, `xxd -r data.txt > data`, then a loop: `file` -> rename to `.gz`/`.bz2` -> `gzip -d` / `bzip2 -d`, or `tar xf` -> `file` again, until `ASCII text`; `cat` | `data.txt` is a hex dump, so `xxd -r` turns it back into bytes; `file` names each layer (the dump itself starts `1f 8b`, gzip) and the tool for it -- the chain was gzip, bzip2, gzip, tar, tar, bzip2, tar, gzip -- and the home folder is read-only, hence a `mktemp -d` work folder. |

Commands I kept retyping: `ssh -p 2220 banditN@bandit.labs.overthewire.org`
(every level -- that is what `bandit.sh` replaces), `cat` on a file found by
something else, and `file` to ask what a file really is (levels 4, 5 and every layer
of level 12). After them came `exit`, because each level is a new login.

## The script

[scripts/bandit.sh](scripts/bandit.sh) takes the level number and connects:

```bash
chmod +x labs/lab08-bandit/scripts/bandit.sh
./labs/lab08-bandit/scripts/bandit.sh 5 2>&1 | tee labs/lab08-bandit/evidence/script-run-level-5.txt
./labs/lab08-bandit/scripts/bandit.sh       2>&1 | tee labs/lab08-bandit/evidence/script-run-no-argument.txt
shellcheck labs/lab08-bandit/scripts/bandit.sh && echo "shellcheck: no findings" | tee labs/lab08-bandit/evidence/shellcheck-clean.txt
```

It refuses, with exit code 2 and a message, when the argument is missing,
is not a number, or is above the last level. `07` is read as 7, not as octal.
`BANDIT_DRY_RUN=1` prints the ssh command without connecting.

Tested 12.12.2026:

```
$ ./bandit.sh
bandit.sh: expected exactly one argument, the level number; got 0.
usage: bandit.sh <level>   (level is a number from 0 to 34)
$ ./bandit.sh abc
bandit.sh: 'abc' is not a level number. Use digits only, e.g. 5.
$ ./bandit.sh 99
bandit.sh: level 99 does not exist; Bandit goes from 0 to 34.
$ BANDIT_DRY_RUN=1 ./bandit.sh 05
Connecting to level 5 as bandit5 on bandit.labs.overthewire.org:2220 ...
dry run: ssh -p 2220 bandit5@bandit.labs.overthewire.org
```

## What did not work the first time

From the levels:

- **The first connection stopped at a question:** `The authenticity of host
  '[bandit.labs.overthewire.org]:2220' can't be established`. SSH had never seen this
  server's key; answering `yes` stored it in `~/.ssh/known_hosts`, and later levels
  connected without asking.
- **`./scripts/bandit.sh 1` -> `No such file or directory`.** After level 0 I ran the
  script while still inside the SSH session (`bandit0@bandit:~$`): the script lives on
  my laptop, not on the Bandit server. `exit` first, then the script.
- **Level 1: `cat -` hung** waiting for keyboard input (Ctrl+C to get out), and
  `cat ./` without the dash answered `Is a directory`. It has to be `./-`.
- **`./scripts/bandit.sh 3,`** (a stray comma) was refused by the script itself:
  `'3,' is not a level number` -- the argument check paid off in real play.
- **Level 12: I left the SSH session in the middle of the unpacking** and typed
  `file data5.bin` on my laptop -- `No such file or directory`: the files were in the
  `/tmp` work folder on the server. Logging back in needed the level-12 password,
  which I had not kept, nor the level-11 one -- so I replayed levels 0-11 from the
  public `bandit0` password with the commands in the table above (about ten minutes),
  then redid the unpacking in a new `mktemp -d` folder. Since then each password goes
  into an unsaved Notepad window, closed at the end, never into a file or the repo.
- **Level 12: `bzip2: mv data6.bin ...` -> `Command 'bzip2:' not found`.** I had pasted
  a line together with its label from my notes; only the part after the colon is the
  command.
- **Level 12: an extra `xxd -r` with no file** just sat waiting for keyboard input, the
  same trap as `cat -` on level 1 -- Ctrl+C.

From the script: a leading zero. Checked on 13.12 in Git Bash: `level=08; echo $((level))`
fails with `08: value too great for base`, because bash reads a number starting with 0
as **octal** (and `07` only works by luck). The script therefore uses `$((10#$level))`,
which forces base 10. A negative number (`-5`) and a decimal (`3.5`) never reach that
line: the `^[0-9]+$` check refuses them first (see the refusal evidence).

## Evidence

- [x] [evidence/script-run-level-5.txt](evidence/script-run-level-5.txt) -- a real connection: `whoami` = bandit5 (password typed at the prompt, not recorded)
- [x] [evidence/script-run-no-argument.txt](evidence/script-run-no-argument.txt) -- the refusal: no argument, `abc`, `-5`, `3.5`, `99`, two arguments; exit code 2 each time
- [x] [evidence/shellcheck-clean.txt](evidence/shellcheck-clean.txt) -- ShellCheck 0.12.0, no findings, exit code 0
- [x] [evidence/gitbush2.png](evidence/gitbush2.png) -- screenshot of the level-5 session: `whoami` = bandit5
- [x] [evidence/gitbush3.png](evidence/gitbush3.png) -- screenshot after level 12: logged in as `bandit13`
- [x] [scripts/bandit.sh](scripts/bandit.sh)
