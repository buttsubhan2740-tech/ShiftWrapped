// EOD report -> Word (.docx) renderer template.
// Requires: Node.js + the `docx` package (npm install -g docx).
// The agent copies this file, swaps the CONTENT arrays below for the day's report, then runs:
//   set NODE_PATH=<global node_modules> && node <copy>.js "out.docx"
// Usage: node make-docx.template.js "report.docx"

const fs = require("fs");
const { Document, Packer, Paragraph, TextRun, HeadingLevel, LevelFormat,
        AlignmentType, BorderStyle } = require("docx");

const out = process.argv[2] || "EOD.docx";

// ---- EDIT THIS BLOCK PER REPORT -------------------------------------------
const TITLE    = "End-of-Day Report";
const SUBTITLE = "Shift: <date> <start> -> <date> <end>";
const SECTIONS = [
  { h: "Summary", body: ["One-paragraph narrative of the shift goes here."] },
  { h: "What I worked on", bullets: ["Project / client — what was done, rough time."] },
  { h: "Time & focus", body: ["Total active app time: ~Xh Ym"], bullets: ["Session: HH:MM–HH:MM (Nm)"] },
  { h: "Client communications", bullets: ["Client — what was sent / decided / chased."] },
  { h: "Output produced", bullets: ["Notable deliverables / exports."] },
  { h: "Notes / follow-ups", bullets: ["Open loops to pick up next shift."] },
];
// ---------------------------------------------------------------------------

const H1 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun(t)] });
const P  = (t) => new Paragraph({ children: [new TextRun(t)] });
const B  = (t) => new Paragraph({ numbering: { reference: "bullets", level: 0 }, children: [new TextRun(t)] });

const children = [
  new Paragraph({ children: [new TextRun({ text: TITLE, bold: true, size: 40, color: "1F3864" })], spacing: { after: 40 } }),
  new Paragraph({ children: [new TextRun({ text: SUBTITLE, size: 24, color: "595959" })],
    border: { bottom: { style: BorderStyle.SINGLE, size: 6, color: "1F3864", space: 6 } }, spacing: { after: 240 } }),
];
for (const s of SECTIONS) {
  children.push(H1(s.h));
  (s.body || []).forEach(t => children.push(P(t)));
  (s.bullets || []).forEach(t => children.push(B(t)));
}

const doc = new Document({
  styles: { default: { document: { run: { font: "Arial", size: 22 } } },
    paragraphStyles: [{ id: "Heading1", name: "Heading 1", basedOn: "Normal", next: "Normal", quickFormat: true,
      run: { size: 26, bold: true, font: "Arial", color: "1F3864" },
      paragraph: { spacing: { before: 240, after: 120 }, outlineLevel: 0 } }] },
  numbering: { config: [{ reference: "bullets", levels: [{ level: 0, format: LevelFormat.BULLET, text: "•",
    alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 720, hanging: 360 } } } }] }] },
  sections: [{ properties: { page: { size: { width: 12240, height: 15840 },
    margin: { top: 1440, right: 1440, bottom: 1440, left: 1440 } } }, children }],
});
Packer.toBuffer(doc).then(buf => { fs.writeFileSync(out, buf); console.log("Wrote " + out); });
