# Importing Word Documents (`.docx`)

Your essays are stored as plain Markdown files in `priv/essays/`. Because Word documents (`.docx`) often contain real footnotes, italics, blockquotes, and a Works Cited page, this repo includes a one-command converter built on **Pandoc**.

You do **not** need to install Pandoc locally if you already have Docker — the script uses your local `pandoc` if available and automatically falls back to the `pandoc/core` Docker image.

## Quick Start

1. Run the import script pointing at any `.docx` essay:

   ```bash
   ./scripts/import-docx.sh ~/Documents/my-seminar-paper.docx
   ```

   Optionally pass a custom URL slug as a second argument:

   ```bash
   ./scripts/import-docx.sh ~/Documents/paper-final-v3.docx kant-and-autonomy
   ```

2. This creates `priv/essays/<slug>.md` with:
   - Ready-to-edit YAML frontmatter (`draft: true` by default so you can proofread first)
   - All Word **footnotes** converted to Markdown footnotes (`[^1]` and `[^1]: ...`)
   - Headings, *italics*, **bold**, blockquotes, and links preserved
   - `Works Cited`, `Bibliography`, or `References` normalized to `## Works Cited` (automatically styled with classic **hanging indents** on the site!)

3. Fill in the frontmatter metadata:

   ```yaml
   ---
   title: "The Archive and the Algorithmic Gaze"
   subtitle: "Memory, Classification, and Epistemic Authority"
   course_code: "HIST 540"
   course: "Seminar in Archival Theory"
   term: "Spring 2026"
   date: 2026-04-18
   citation_style: "Chicago"
   tags:
     - archives
     - epistemology
     - historiography
   abstract: "A concise 1–2 sentence overview displayed on the archive page."
   draft: false
   ---
   ```

4. Preview locally (`docker compose up` -> `http://localhost:4000`). Drafts appear with a **Draft** badge in development and are automatically hidden in production until you change `draft: false`.

## Formatting Tips

- **Footnotes**: Make sure your Word doc uses real Word footnotes (References → Insert Footnote). Pandoc converts them into `[^1]` references that become interactive, clickable bidirectional notes on the site — plus an automatic "Notes" link in the Table of Contents.
- **Works Cited / Bibliography**: Keep each bibliographic entry as its own paragraph under a `## Works Cited` (or `## Bibliography` / `## References`) heading. The site automatically renders hanging indents for every entry in that section.
- **Table of Contents**: Use `##` (Heading 2) for main sections and `###` (Heading 3) for subsections. They automatically populate the sticky reading sidebar.
- **Line breaks in Works Cited**: If Word used soft line breaks instead of paragraph breaks between citations, just add a blank line between each entry in the generated `.md` file.
