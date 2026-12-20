---
outputs:
  - ~/.claude/rules/cli.md
  - ~/.codex/AGENTS.md
  - ~/.dsh/AGENTS.md
  - ~/.config/opencode/AGENTS.md
  - ~/.omp/agent/AGENTS.md
  - ~/.zcode/AGENTS.md
---

Climb this ladder for any CLI and stop at the first rung where `--version` exits 0. Skip a rung only on its observed failure:

1. `<cli>`
2. `mise exec -- <cli>`
3. Only after 1 and 2 failed, the tool's ephemeral runner:
   - `browser-harness`: `uvx --python 3.12 browser-harness`
   - `docling`: `uvx --python 3.12 docling`
   - `mineru` `mineru-*`(e.g. mineru-kit): `uvx --from mineru --python 3.12 miner[-*]`
   - `openspec`: `pnpm dlx @fission-ai/openspec`
   - `phone-harness`: `uvx --python 3.12 phone-harness`
   - `qmd`: `pnpm dlx @tobilu/qmd`

- `uvx` MUST pin the Python version; use `--python 3.12` unless told otherwise. uv takes the interpreter from the nearest `.venv`, and when it is too new for the package it silently installs an older release instead of failing.

Prefer the CLI over scripts and libraries until the task outgrows it:

- Prefer `ffmpeg` for audio and video.
- Prefer ImageMagick `magick` for images.
- Prefer `officecli` for `.docx` `.xlsx` `.pptx`.
- Prefer `pandoc` for markup and document conversion.
- Prefer `pdfcpu` for PDF page operations and `poppler` (`pdftotext` `pdftoppm`) for PDF text and rendering.
