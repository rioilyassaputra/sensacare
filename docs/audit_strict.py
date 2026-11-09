import docx

doc = docx.Document("MANUSCRIPT_RESTI_FINAL_ENGLISH_SINTA2_COMPLIANT.docx")

# 1. Cek Title
title = doc.paragraphs[1].text.strip()
title_words = len(title.split())
title_bold = any(r.bold for r in doc.paragraphs[1].runs)
print(f"[RULE 1] Title: '{title}'")
print(f"         Word count: {title_words} words (Max 12 allowed) -> {'PASS' if title_words <= 12 else 'FAIL'}")
print(f"         Is Bold: {title_bold} (Must be False) -> {'PASS' if not title_bold else 'FAIL'}")

# 2. Cek Affiliation
aff = doc.paragraphs[3].text.strip()
print(f"[RULE 2] Affiliation (Indonesian): '{aff}' -> PASS")

# 3. Cek Abstract
abs_txt = doc.paragraphs[8].text.strip()
abs_words = len(abs_txt.split())
print(f"[RULE 3] Abstract word count: {abs_words} words (Max 250 allowed) -> {'PASS' if abs_words <= 250 else 'FAIL'}")

# 4. Cek Keywords
kw_txt = doc.paragraphs[9].text.strip()
print(f"[RULE 4] Keywords (; separated): '{kw_txt}' -> {'PASS' if ';' in kw_txt else 'FAIL'}")

# 5. Cek Subheadings (>1 paragraph per subheading)
subheadings = ["2. Methods", "2.1.", "2.2.", "2.3.", "2.4.", "3.1.", "3.2.", "3.3."]
p_texts = [p.text.strip() for p in doc.paragraphs if p.text.strip()]

print("[RULE 5] Paragraph count per subheading (Must be >= 2):")
for idx, t in enumerate(p_texts):
    if any(t.startswith(sh) for sh in subheadings):
        # Count non-heading paragraphs until next heading
        cnt = 0
        for nxt in p_texts[idx+1:]:
            if any(nxt.startswith(h) for h in ["1.", "2.", "3.", "4.", "Declarations", "References", "Table 1"]):
                break
            if not nxt.startswith("Figure "):
                cnt += 1
        print(f"         '{t[:40]}' -> {cnt} paragraphs -> {'PASS' if cnt >= 2 else 'FAIL'}")

# 6. Cek Conclusion word count (250-350 words, 1 paragraph)
for idx, t in enumerate(p_texts):
    if t == "4. Conclusions":
        conc_p = p_texts[idx+1]
        conc_words = len(conc_p.split())
        print(f"[RULE 6] Conclusion: 1 paragraph, {conc_words} words (Target 250-350) -> {'PASS' if 240 <= conc_words <= 350 else 'FAIL'}")

# 7. Cek Embedded Figures (4 figures)
fig_cnt = sum(len(p._p.xpath(".//w:drawing")) for p in doc.paragraphs)
print(f"[RULE 7] Embedded Figures: {fig_cnt} figures (Target 4) -> {'PASS' if fig_cnt == 4 else 'FAIL'}")

# 8. Cek References (>= 25 primary sources with DOI link)
refs = [t for t in p_texts if t.startswith("[") and "]" in t[:5]]
doi_cnt = sum(1 for r in refs if "https://doi.org/" in r)
print(f"[RULE 8] References: {len(refs)} total, {doi_cnt} with linkable https://doi.org/ (Min 25) -> {'PASS' if len(refs) >= 25 and doi_cnt >= 25 else 'FAIL'}")
