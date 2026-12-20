---
outputs:
  - ~/.claude/rules/cli.md
  - ~/.codex/AGENTS.md
  - ~/.dsh/AGENTS.md
  - ~/.config/opencode/AGENTS.md
  - ~/.omp/agent/AGENTS.md
  - ~/.zcode/AGENTS.md
---

- If `browser-harness` is not on `$PATH`, use `uvx --python 3.12 browser-harness` in its place.
- If `docling` is not on `$PATH`, use `uvx --python 3.12 docling` in its place.
- If `mineru` `mineru-*`(e.g. mineru-kit) is not on `$PATH`, use `uvx --from mineru --python 3.12 miner[-*]` in its place.
- If `openspec` is not on `$PATH`, use `pnpm dlx @fission-ai/openspec` in its place.
- If `phone-harness` is not on `$PATH`, use `uvx --python 3.12 phone-harness` in its place.
- If `qmd` is not on `$PATH`, use `pnpm dlx @tobilu/qmd` in its place.
- `uvx` MUST pin the Python version; use `--python 3.12` unless told otherwise. uv takes the interpreter from the nearest `.venv`, and when it is too new for the package it silently installs an older release instead of failing.

Reach for the installed CLI first when it is on `$PATH`; switch to scripts and libraries once the task outgrows it:

- Prefer `ffmpeg` for audio and video.
- Prefer ImageMagick `magick` for images.
- Prefer `officecli` for `.docx` `.xlsx` `.pptx`.
- Prefer `pandoc` for markup and document conversion.
- Prefer `pdfcpu` for PDF page operations and `poppler` (`pdftotext` `pdftoppm`) for PDF text and rendering.
