# -*- coding: utf-8 -*-
"""Apply the approved Option B edits to the two local PawPal docx files.

Edits mirror the Google Doc updates the user made on 20 Nov 2026:
  SRS:  FR-REC-01..11 Future -> MVP; FR-FILE-08 reworded; FR-DASH-05/06 added;
        cover v1.0 / 20 November 2026; status "1.0 - Baselined"; revision row 1.0.
  Master: Pet Health Records module row reworded.
All text edits keep the first run's formatting; new table rows are deep
copies of an existing row so formatting is identical.
"""
import copy, sys
sys.path.insert(0, r"C:/Users/vince/AppData/Roaming/kimi-desktop/daimon-share/daimon/runtime/kimi-code/home/plugins/managed/kimi-word/skills/kimi-word/scripts/verify")
import opc

NEW_FILE08 = ("Manual pet-profile entry, photo upload and record attachments "
              "(images/documents on records) are supported; document OCR is "
              "excluded from MVP.")

FR_DASH_05 = ("Home supports pull-to-refresh and shows a clear offline/read-only "
              "indicator when connectivity is unavailable.")
FR_DASH_06 = ("Cached data that may be stale is visually distinguished from fresh "
              "data on Home and Scheduler.")

REV_NOTE = ("Records scope confirmed in MVP (FR-REC-01 to 11 upgraded to MVP); "
            "FR-DASH-05/06 added; document baselined.")

NEW_PET_HEALTH = ("Store and manage veterinary appointment and vaccination records "
                  "with reminders and uploaded attachments (health documents or "
                  "photos). Weight tracking is a future enhancement.")


def set_cell_text(cell, text):
    """Replace a cell's text, keeping the first run's character formatting."""
    p = cell.paragraphs[0]
    if not p.runs:
        p.add_run(text)
        return
    p.runs[0].text = text
    for r in p.runs[1:]:
        r.text = ""


def replace_in_paragraph(p, old, new):
    """Replace `old` with `new` inside a paragraph, preserving run formatting
    for unchanged text. Returns True if replaced."""
    full = "".join(r.text for r in p.runs)
    if old not in full:
        return False
    # single-run fast path
    for r in p.runs:
        if old in r.text:
            r.text = r.text.replace(old, new)
            return True
    # spanning multiple runs: put the joined new text in the first run of the span
    pos, start_idx, end_idx, acc = 0, None, None, ""
    for i, r in enumerate(p.runs):
        acc += r.text
        if start_idx is None and len(acc) > full.index(old):
            start_idx = i
        if start_idx is not None and len(acc) >= full.index(old) + len(old):
            end_idx = i
            break
    if start_idx is None:
        return False
    idx = full.index(old)
    prefix_len = idx - sum(len(r.text) for r in p.runs[:start_idx])
    tail_len = (idx + len(old)) and (sum(len(r.text) for r in p.runs[:end_idx + 1]) - (idx + len(old)))
    first = p.runs[start_idx]
    first.text = first.text[:prefix_len] + new + p.runs[end_idx].text[len(p.runs[end_idx].text) - tail_len:]
    for r in p.runs[start_idx + 1:end_idx + 1]:
        r.text = ""
    return True


def iter_rows(doc):
    for t in doc.tables:
        for row in t.rows:
            yield t, row


def edit_srs(path):
    with opc.edit_docx(path) as doc:
        # 1) FR-REC priorities Future -> MVP
        n_rec = 0
        for t, row in iter_rows(doc):
            cells = row.cells
            if cells[0].text.strip() in {f"FR-REC-{i:02d}" for i in range(1, 12)}:
                if cells[2].text.strip() != "MVP":
                    set_cell_text(cells[2], "MVP")
                    n_rec += 1
        assert n_rec == 11, f"expected 11 FR-REC rows, edited {n_rec}"

        # 2) FR-FILE-08 rewording
        done = False
        for t, row in iter_rows(doc):
            cells = row.cells
            if cells[0].text.strip() == "FR-FILE-08":
                set_cell_text(cells[1], NEW_FILE08)
                done = True
                break
        assert done, "FR-FILE-08 not found"

        # 3) add FR-DASH-05 / FR-DASH-06 after FR-DASH-04 (deepcopy row = same format)
        done = False
        for t, row in iter_rows(doc):
            cells = row.cells
            if cells[0].text.strip() == "FR-DASH-04":
                tr = row._tr
                tr05 = copy.deepcopy(tr)
                tr06 = copy.deepcopy(tr)
                tr.addnext(tr06)
                tr.addnext(tr05)
                from docx.table import _Row
                r05 = _Row(tr05, t)
                r06 = _Row(tr06, t)
                set_cell_text(r05.cells[0], "FR-DASH-05")
                set_cell_text(r05.cells[1], FR_DASH_05)
                set_cell_text(r05.cells[2], "MVP")
                set_cell_text(r06.cells[0], "FR-DASH-06")
                set_cell_text(r06.cells[1], FR_DASH_06)
                set_cell_text(r06.cells[2], "MVP")
                done = True
                break
        assert done, "FR-DASH-04 not found"

        # 4) cover page version + subtitle
        n_cov = 0
        for p in doc.paragraphs:
            if "Draft v0.9" in "".join(r.text for r in p.runs):
                assert replace_in_paragraph(p, "Draft v0.9  |  16 November 2026",
                                            "v1.0  |  20 November 2026")
                n_cov += 1
            if "Prepared as a team-review working specification" in "".join(r.text for r in p.runs):
                assert replace_in_paragraph(p, "Prepared as a team-review working specification",
                                            "Baselined for design and implementation")
                n_cov += 1
        assert n_cov == 2, f"cover edits: {n_cov}"

        # 5) Document Control status + revision-history row
        done_status = done_rev = False
        for t in doc.tables:
            # revision history table: header row contains "Version" and "Date"
            hdr = [c.text.strip() for c in t.rows[0].cells]
            if hdr[:2] == ["Version", "Date"]:
                tr = copy.deepcopy(t.rows[-1]._tr)
                t.rows[-1]._tr.addnext(tr)
                from docx.table import _Row
                newr = _Row(tr, t)
                set_cell_text(newr.cells[0], "1.0")
                set_cell_text(newr.cells[1], "20 Nov 2026")
                set_cell_text(newr.cells[2], REV_NOTE)
                done_rev = True
            for row in t.rows:
                cells = row.cells
                if len(cells) == 2 and cells[0].text.strip() == "Version / status":
                    if "not baselined" in cells[1].text:
                        set_cell_text(cells[1], "1.0 – Baselined")
                        done_status = True
        assert done_status, "status cell not found"
        assert done_rev, "revision history table not found"

    print("SRS edits applied")


def edit_master(path):
    with opc.edit_docx(path) as doc:
        done = False
        for t, row in iter_rows(doc):
            cells = row.cells
            if cells[0].text.strip() == "Pet Health Records":
                set_cell_text(cells[1], NEW_PET_HEALTH)
                done = True
                break
        assert done, "Pet Health Records row not found"
    print("Master edits applied")


if __name__ == "__main__":
    edit_srs(sys.argv[1])
    edit_master(sys.argv[2])
