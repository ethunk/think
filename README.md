# Marginalia

A personal academic essay journal built with **Elixir**, **Phoenix 1.8**, and **LiveView**. Essays are stored as version-controlled Markdown files with full footnote support, hanging-indent Works Cited sections, automatic Table of Contents navigation, topic filtering, and warm light/dark reading themes. No database required.

## Quick Start (Docker)

Start the development server with live reload:

```bash
docker compose up --build
```

Then open [http://localhost:4000](http://localhost:4000).

## Personalize the Site

Edit [`lib/think/site.ex`](lib/think/site.ex) to set your site name, tagline, author name, graduate program, bio, research interests, and links.

## Adding Essays (Including from Word `.docx`)

All essays live in `priv/essays/*.md`. To convert an existing Word document (preserving **footnotes**, italics, blockquotes, and **Works Cited**):

```bash
./scripts/import-docx.sh ~/Documents/my-essay.docx
```

See [`DOCX_GUIDE.md`](DOCX_GUIDE.md) for full details and formatting tips. The script uses local `pandoc` if installed, or automatically falls back to Docker (`pandoc/core`).

Three sample essays are included in `priv/essays/` so you can preview footnotes, Table of Contents navigation, and Works Cited formatting right away.

## Running Tests

```bash
docker compose run --rm -e MIX_ENV=test web sh -c "mix deps.get && mix test"
```

## Production Build & Deployment

This project ships with a multi-stage production `Dockerfile` that builds a self-contained OTP release running as a non-root user with a built-in `/health` check.

Generate a secret key base:

```bash
docker compose run --rm web mix phx.gen.secret
```

Test the exact production container locally:

```bash
SECRET_KEY_BASE=your_generated_secret PHX_HOST=localhost docker compose --profile prod up --build
```

When deploying publicly (Fly.io, Railway, Render, Hetzner/VPS with Caddy or nginx, etc.), copy `.env.example` as a reference and set:

- `SECRET_KEY_BASE` (required)
- `PHX_HOST` (your public domain, e.g. `essays.yourdomain.com`)
- `PORT` (defaults to `4000`)
