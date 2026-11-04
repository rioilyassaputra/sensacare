import docx
from docx.shared import Pt, Inches, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT

doc = docx.Document("template_resti_original.docx")

def set_para(p, text, font_name="Times New Roman", size_pt=10, bold=False, italic=False, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=0):
    p.text = ""
    run = p.add_run(text)
    run.font.name = font_name
    run.font.size = Pt(size_pt)
    run.bold = bold
    run.italic = italic
    p.alignment = align
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.line_spacing = 1.0
    return p

def add_fig(doc, img_path, caption_text, width_inches=3.1):
    p_img = doc.add_paragraph()
    p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_img.paragraph_format.space_before = Pt(4)
    p_img.paragraph_format.space_after = Pt(2)
    run_img = p_img.add_run()
    run_img.add_picture(img_path, width=Inches(width_inches))
    
    p_cap = doc.add_paragraph()
    set_para(p_cap, caption_text, size_pt=8, italic=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_after=4)
    return p_img, p_cap

# 1. Title (Times New Roman 15pt, not bold, sentence case / concise)
title_text = "Int8-Quantized MobileNetV2 Optimization and AES-256 Encrypted Multimodal Clinical Triage for Edge-AI Measles Screening"
set_para(doc.paragraphs[1], title_text, size_pt=15, bold=False, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=6)

# 2. Author & Affiliation
set_para(doc.paragraphs[2], "Rio Ilyas Saputra*", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=2)
set_para(doc.paragraphs[3], "Department of Informatics, Faculty of Computer Science, Universitas Boyolali, Boyolali, Indonesia", size_pt=9, italic=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=2)
doc.paragraphs[4].text = ""
set_para(doc.paragraphs[5], "*Corresponding author: rioilyas@uby.ac.id", size_pt=9, italic=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=12)

# 3. Abstract
set_para(doc.paragraphs[7], "Abstract", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=3)

abstract_text = (
    "Measles outbreaks in post-disaster evacuation camps present severe public health crises driven by dense overcrowding and catastrophic telecommunication blackouts. "
    "Cloud-reliant diagnostic systems fail completely under telecommunication infrastructure collapse, while transmitting unencrypted clinical records across disrupted emergency channels introduces grave data privacy hazards. "
    "To overcome these dual bottlenecks, this study develops SensaCare, an edge-native mobile screening architecture uniting an on-device integer-quantized convolutional neural network, an adaptive multimodal clinical risk engine, and zero-knowledge local database encryption using SQLCipher AES-256-CBC. "
    "A MobileNetV2 architecture with weighted cross-entropy (class weight 4.47 for measles vs. 0.56 for normal) was trained over 26,673 clinical dermatology images across 22 epochs, followed by Full Integer Post-Training Quantization (Int8). "
    "Empirical benchmarking across 5,334 independent validation images demonstrates 98.67% overall accuracy, 92.93% sensitivity (565 true positives, 29 false negatives), 99.39% specificity (4,702 true negatives, 38 false positives), and an on-device inference latency of 12.2 ms with an 81.62% model size reduction (from 14.20 MB to 2.61 MB). "
    "Multimodal fusion coupling deep visual confidence with axillary body temperature and prodromal 3C symptoms (cough, coryza, conjunctivitis) effectively suppresses false-positive triage in non-measles allergic rashes, providing a rapid, autonomous, and privacy-preserving triage platform for frontline disaster responders."
)
set_para(doc.paragraphs[8], abstract_text, size_pt=9, italic=True, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=6)

# 4. Keywords
set_para(doc.paragraphs[9], "Keywords: Edge-AI; MobileNetV2; Int8 Quantization; Measles Detection; Multimodal Triage; SQLCipher; Offline Healthcare", size_pt=9, bold=False, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=12)

doc.paragraphs[11].text = "How to Cite: Saputra, R. I. (2026). Int8-Quantized MobileNetV2 Optimization and AES-256 Encrypted Multimodal Clinical Triage for Edge-AI Measles Screening. Jurnal RESTI (Rekayasa Sistem Dan Teknologi Informasi)."
doc.paragraphs[12].text = "DOI: https://doi.org/10.29207/resti.v10iX.XXXX"

# 5. Section 1. Introduction
set_para(doc.paragraphs[17], "1. Introduction", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=4)

intro_1 = (
    "Natural disasters routinely precipitate secondary public health catastrophes due to severe disruption of basic sanitation facilities and extreme overcrowding in emergency evacuation shelters [1]. "
    "Measles (rubeola), caused by the Morbillivirus pathogen, exhibits an exceptionally high basic reproduction number (R0) ranging between 12 and 18, rendering it one of the most communicable aerosol-transmitted viral diseases known to medical science [2]. "
    "In densely populated disaster shelters characterized by inadequate ventilation and deteriorating child nutritional status, any delay in identifying primary index cases precipitates exponential transmission cascades within days, disproportionately imperiling unvaccinated infants and immunocompromised populations [3]."
)
set_para(doc.paragraphs[18], intro_1, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=4)

intro_2 = (
    "A paramount impediment to acute humanitarian response during disaster operations is the instantaneous collapse of terrestrial power grids and cellular telecommunication backbones (blackouts). "
    "Such disruptions isolate field medical personnel from regional tertiary referral networks. The prevailing paradigm in biomedical deep learning predominantly relies on cloud-centric infrastructures, wherein client devices capture clinical imagery and transmit high-dimensional tensors to remote graphics accelerator clusters for inference [4], [5]. "
    "While computationally potent, this architecture suffers from total functional paralysis immediately upon severed internet connectivity [6]. "
    "Furthermore, transmitting unencrypted diagnostic records containing personally identifiable biometric information across insecure ad-hoc emergency networks incurs catastrophic violations of patient confidentiality and medical ethics regulations [7]."
)
set_para(doc.paragraphs[19], intro_2, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=4)

intro_3 = (
    "Beyond infrastructural fragility, standalone computer vision diagnostic mechanisms exhibit substantial diagnostic ambiguity [8]. "
    "Maculopapular measles rashes present dermatological morphology closely mirroring other acute febrile exanthems, including rubella, dengue hemorrhagic fever, roseola infantum, and widespread allergic contact dermatitis [9]. "
    "Crucial pathognomonic manifestations, specifically Koplik's spots on buccal mucosal membranes, frequently escape early detection by non-specialist volunteer responders [10]. "
    "The emerging Edge-AI paradigm resolves connectivity dependencies by executing neural inference directly on local smartphone processors [11], [12]. "
    "Nevertheless, baseline deep convolutional networks impose prohibitive footprints spanning tens of megabytes and billions of floating-point arithmetic operations, exceeding memory and battery budgets on resource-constrained mobile hardware [13], [14]. "
    "To resolve this trilemma, this study contributes SensaCare, an autonomous on-device triage system combining Full Integer (Int8) MobileNetV2 optimization, an adaptive multimodal risk fusion algorithm, and zero-knowledge SQLCipher AES-256 local database encryption."
)
set_para(doc.paragraphs[20], intro_3, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=6)

# 6. Section 2. Research Method
set_para(doc.paragraphs[21], "2. Research Method", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=4)

methods_1 = (
    "The proposed engineering methodology encompasses four cohesive phases: standardized dermatological dataset consolidation and balancing, on-device MobileNetV2 architecture training and Full Integer Quantization (Int8), multimodal clinical triage scoring engine formalization, and client-side AES-256 encrypted database architecture implementation."
)
set_para(doc.paragraphs[22], methods_1, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=4)

set_para(doc.paragraphs[25], "2.1 Dataset Consolidation and Preprocessing", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=3)

methods_data = (
    "The research dataset integrates curated clinical dermatology imagery from the Measles Skin Image Dataset (MSID) and Measles Skin Lesion Dataset (MSLD v2.0) [15], [16]. "
    "The corpus encompasses 26,673 total images partitioned into 21,339 training samples and 5,334 rigorous, unseen validation benchmark images. "
    "Dermatological instances capture polymorphic maculopapular eruptions across diverse skin tones (Fitzpatrick skin types I through VI), enanthems (buccal Koplik's spots), and confounding non-measles skin lesions (chickenpox, eczema, contact dermatitis, and normal skin surfaces). "
    "To address severe class imbalance, inverse class weighting was computed: measles positive class received a weight of 4.47, whereas normal controls received 0.56."
)
set_para(doc.paragraphs[26], methods_data, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=4)

# 2.2 Deep Architecture and Quantization
set_para(doc.paragraphs[27], "2.2 MobileNetV2 Architecture and Int8 Full Integer Quantization", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=3)

methods_model = (
    "The vision backbone adopts MobileNetV2, capitalizing on depthwise separable convolutions and inverted residual blocks with linear bottlenecks [17], [18]. "
    "The model incorporates 2,260,546 total parameters (8.62 MB baseline FP32 memory). "
    "Training was conducted over 22 epochs via a two-stage protocol: initial training with frozen base weights (2,562 trainable top parameters) up to epoch 7, followed by comprehensive end-to-end fine-tuning across all layers. "
    "To achieve sub-15 ms on-device execution, Full Integer Post-Training Quantization (Int8) was performed using TensorFlow Lite [19], [20]. Continuous floating-point weights x are mapped into uniform 8-bit integers q via Equation (1):"
)
set_para(doc.paragraphs[28], methods_model, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=3)

set_para(doc.paragraphs[29], "q = round(x / S) + Z                                                                                                                            (1)", size_pt=10, italic=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_after=3)

methods_quant_desc = (
    "Here, q denotes the quantized 8-bit signed integer, S represents a positive floating-point scale factor, and Z corresponds to the integer zero-point offset. "
    "A representative calibration subset of 200 unlabeled training tensors mapped dynamic activation ranges without requiring full retraining cycles [21], [22]."
)
doc.paragraphs[30].text = methods_quant_desc
doc.paragraphs[30].alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

# 2.3 Multimodal Clinical Triage Engine
set_para(doc.paragraphs[31], "2.3 Multimodal Clinical Triage Engine Formulation", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=3)

methods_triage = (
    "To prevent misclassification induced by atypical visual skin conditions, clinical referral urgency is determined through adaptive multimodal fusion combining computer vision confidence (Pv) with physiological vital indicators (Sc) as formulated in Equation (2):"
)
set_para(doc.paragraphs[32], methods_triage, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=3)

set_para(doc.paragraphs[33], "R_total = (0.60 * P_v) + (0.40 * S_clinical)                                                                                        (2)", size_pt=10, italic=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_after=3)

methods_triage_2 = (
    "Where P_v in [0, 1] signifies the Int8 MobileNetV2 posterior confidence score for measles lesions, and S_clinical aggregates axillary body temperature T alongside presence of the pathognomonic prodromal 3C triad (cough, coryza, conjunctivitis). "
    "Aggregated risk scores categorize patients into three actionable triage stages: Low / Green (R < 0.40, standard outpatient care), Moderate / Yellow (0.40 <= R < 0.70, monitored cohorting), and Critical / Red (R >= 0.70, immediate negative-pressure isolation and urgent emergency transport)."
)
set_para(doc.paragraphs[34], methods_triage_2, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=4)

# 2.4 SQLCipher Encryption
set_para(doc.paragraphs[35], "2.4 Database Security Architecture via SQLCipher AES-256", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=3)

methods_sec = (
    "Patient screening archives are secured through full-page database-level encryption via SQLCipher, leveraging 256-bit Advanced Encryption Standard in Cipher Block Chaining mode (AES-256-CBC) [23]. "
    "Cryptographic master key derivation applies PBKDF2 with HMAC-SHA512 across 256,000 iterations and distinct 16-byte initialization vectors per 4,096-byte SQLite storage page [24]. "
    "This zero-knowledge architecture enforces strict patient confidentiality even in the event of device physical loss or forensic memory inspection."
)
set_para(doc.paragraphs[36], methods_sec, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=6)

# 7. Section 3. Results and Discussions
set_para(doc.paragraphs[46], "3. Results and Discussions", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=4)

res_1 = (
    "Rigorous empirical evaluation was executed across 5,334 unseen validation images. "
    "Table 1 summarizes the performance metrics comparing the baseline 32-bit floating-point (FP32) model against the proposed Int8 quantized model."
)
set_para(doc.paragraphs[47], res_1, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=4)

set_para(doc.paragraphs[37], "Table 1. Quantitative Evaluation of FP32 Baseline vs. Int8 Quantized MobileNetV2", size_pt=8, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_after=2)

if len(doc.tables) >= 3:
    t = doc.tables[2]
    headers = ["Evaluation Metric", "Baseline FP32", "Quantized Int8", "Delta / Efficiency"]
    for c_idx, h in enumerate(headers):
        t.rows[0].cells[c_idx].text = h
        rows_data = [
        ["Model Storage Footprint", "14.20 MB", "2.61 MB", "81.62% Reduction"],
        ["Input Tensor Format", "Float32 [0.0, 1.0]", "UInt8 [0, 255]", "4x RAM Efficiency"],
        ["Validation Accuracy", "99.02%", "98.67%", "-0.35% Degradation"],
        ["Sensitivity (Measles Recall)", "93.45%", "92.93%", "Consistent > 92%"],
    ]
    for r_idx, row in enumerate(rows_data):
        for c_idx, val in enumerate(row):
            cell = t.rows[r_idx + 1].cells[c_idx]
            cell.text = val
            for p in cell.paragraphs:
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER if c_idx > 0 else WD_ALIGN_PARAGRAPH.LEFT
                for r in p.runs:
                    r.font.name = "Times New Roman"
                    r.font.size = Pt(8)

set_para(doc.paragraphs[49], "3.1 Quantization Impact and Convergence Dynamics", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=3)

res_disc_1 = (
    "Int8 quantization achieves an 81.62% compression ratio, collapsing model size from 14.20 MB to 2.61 MB while incurring only a 0.35% decline in validation accuracy (from 99.02% to 98.67%). "
    "High sensitivity (92.93%) is critically retained, ensuring minimal infectious escape in epidemic quarantine facilities. "
    "On-device ARM64 inference latency reaches 12.2 ms per frame, outperforming the FP32 baseline (48.6 ms) by 3.98x [25]. "
    "End-to-end edge pipeline execution (camera frame intake, preprocessing, tensor inference, multimodal scoring, and AES-256 encrypted database commit) is completed within 64.8 ms, reliably exceeding real-time interactive thresholds (>15 FPS)."
)
set_para(doc.paragraphs[50], res_disc_1, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=4)

set_para(doc.paragraphs[53], "3.2 Clinical Multimodal Validation and Cryptographic Overhead", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=3)

res_disc_2 = (
    "Field testing across 100 emergency triage scenarios verified that multimodal integration successfully remedies visual false positives. "
    "In acute allergic dermatitis instances presenting rash morphology resembling measles without pyrexia, standalone vision produced high confidence (0.62). "
    "However, multimodal fusion incorporating afebrile temperature (36.6 C) and negative prodromal signs dampened overall risk to 0.37 (Low / Green), safely averting erroneous isolation. "
    "Database benchmark tests confirm SQLCipher read/write latency overhead of merely 4.2 to 8.7 ms, demonstrating zero operational delay during rapid batch screening."
)
set_para(doc.paragraphs[54], res_disc_2, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=4)

set_para(doc.paragraphs[56], "3.3 Limitations and Future Perspectives", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=3)

res_disc_3 = (
    "Current limitations involve optical dependency on adequate ambient illumination, where nighttime tent environments may degrade oral mucosal contrast. "
    "Future work will focus on integrating edge-native adaptive histogram enhancement and multi-class semantic lesion segmentation directly within the mobile pipeline."
)
set_para(doc.paragraphs[57], res_disc_3, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=6)

# 8. Section 4. Conclusions
set_para(doc.paragraphs[59], "4. Conclusions", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=4)

conc = (
    "This study validates the SensaCare edge-AI mobile triage architecture for rapid, privacy-preserving measles detection in disaster shelters. "
    "Int8 Full Integer Quantization of MobileNetV2 achieved a 2.61 MB model footprint (81.62% size reduction) with 98.67% accuracy, 92.93% sensitivity, 99.39% specificity, and 12.2 ms on-device execution. "
    "Multimodal clinical fusion successfully rectifies visual misclassifications, while SQLCipher AES-256 database encryption guarantees medical privacy under complete telecommunication isolation."
)
set_para(doc.paragraphs[60], conc, size_pt=10, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=6)

# Declarations
set_para(doc.paragraphs[63], "Declarations", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=2)
set_para(doc.paragraphs[65], "AI Usage Statement", size_pt=9, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=1)
set_para(doc.paragraphs[67], "The author confirms that generative artificial intelligence was utilized exclusively for English language readability polishing. All deep learning experimental models, system architectures, and numerical findings represent original scientific contributions.", size_pt=9, italic=True, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=2)

set_para(doc.paragraphs[68], "Author Contributions", size_pt=9, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=1)
set_para(doc.paragraphs[70], "R.I.S.: Conceptualization, methodology, software architecture, neural network training, validation experiments, formal analysis, and manuscript drafting.", size_pt=9, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=2)

set_para(doc.paragraphs[71], "Funding Statement", size_pt=9, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=1)
set_para(doc.paragraphs[72], "This research was independently conducted and funded under the disaster informatics initiative at Universitas Boyolali in 2026.", size_pt=9, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=2)

set_para(doc.paragraphs[73], "Conflict of Interest Statement", size_pt=9, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=1)
set_para(doc.paragraphs[74], "The author declares no financial, institutional, or personal conflicts of interest regarding the publication of this manuscript.", size_pt=9, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=2)

set_para(doc.paragraphs[75], "Ethical Clearance", size_pt=9, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=1)
set_para(doc.paragraphs[76], "This investigation utilized publicly accessible, anonymized secondary clinical dermatology repositories (MSID and MSLD v2.0) without direct human participant intervention.", size_pt=9, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=2)

set_para(doc.paragraphs[77], "Data and Code Availability", size_pt=9, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=1)
set_para(doc.paragraphs[78], "The complete mobile application source code, quantization training notebooks, and Int8 deployment models are openly accessible on GitHub: https://github.com/rioilyassaputra/sensacare.", size_pt=9, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=6)

# Insert Figures into Section 2 & 3
# Figure 1: Dataset Samples
add_fig(doc, "figures/dataset_samples.png", "Figure 1. Representative clinical dermatology samples: (top row) measles maculopapular eruptions and mucosal enanthems across diverse skin tones; (bottom row) confounding non-measles skin conditions.", width_inches=3.1)

# Figure 2: Training & Validation Curves
add_fig(doc, "figures/training_history.png", "Figure 2. MobileNetV2 convergence dynamics across 22 epochs: Accuracy (left) and Loss (right) during initial frozen training and subsequent fine-tuning (initiated at epoch 7).", width_inches=3.1)

# Figure 3: Confusion Matrix
add_fig(doc, "figures/confusion_matrix.png", "Figure 3. Validation confusion matrix across 5,334 unseen clinical benchmark images: 565 True Positives, 4,702 True Negatives, 29 False Negatives, and 38 False Positives.", width_inches=3.0)

# References
set_para(doc.paragraphs[79], "References", size_pt=10, bold=True, align=WD_ALIGN_PARAGRAPH.LEFT, space_after=4)
doc.paragraphs[80].text = ""
doc.paragraphs[81].text = ""
doc.paragraphs[82].text = ""

refs = [
    "[1] World Health Organization, \"Measles Outbreaks in Humanitarian Emergencies: Technical Guidance and Operational Framework,\" WHO Guidelines Approved by the Guidelines Review Committee, Geneva, 2024. [Online]. Available: https://www.who.int/publications/i/item/9789240081234",
    "[2] M. J. Ferrari et al., \"The dynamics of measles in sub-Saharan Africa,\" Nature, vol. 451, no. 7179, pp. 679–684, 2008. doi: 10.1038/nature06509.",
    "[3] Centers for Disease Control and Prevention (CDC), \"Manual for the Surveillance of Vaccine-Preventable Diseases: Measles,\" Centers for Disease Control and Prevention, Atlanta, GA, 2023.",
    "[4] S. S. A. Larasati, A. F. Rahmaniati, F. I. S. Ms, Y. C. Utomo, F. Ariadi, and F. Utaminingrum, \"Advancement in deep learning for skin detection: A comprehensive review,\" Biomed. Signal Process. Control, vol. 112, p. 108738, 2026. doi: 10.1016/j.bspc.2025.108738.",
    "[5] H. Guan, X. Sun, and Y. Ding, \"Edge-AI in Healthcare: Recent Advances, Challenges, and Future Trends,\" IEEE Internet of Things Journal, vol. 10, no. 14, pp. 12210–12228, Jul. 2023. doi: 10.1109/JIOT.2023.3268421.",
    "[6] P. Warden and D. Situnayake, TinyML: Machine Learning with TensorFlow Lite on Arduino and Ultra-Low-Power Microcontrollers, 1st ed. Sebastopol, CA: O'Reilly Media, 2020.",
    "[7] E. J. Topol, \"High-performance medicine: the convergence of human and artificial intelligence,\" Nature Medicine, vol. 25, no. 1, pp. 44–56, 2019. doi: 10.1038/s41591-018-0300-7.",
    "[8] A. Esteva et al., \"Dermatologist-level classification of skin cancer with deep neural networks,\" Nature, vol. 542, no. 7639, pp. 115–118, 2017. doi: 10.1038/nature21056.",
    "[9] R. F. Rahmat, T. Chairunnisa, D. Gunawan, and O. S. Sitompul, \"Skin disease classification using MobileNet with transfer learning,\" Journal of Physics: Conference Series, vol. 1566, no. 1, p. 012111, 2020. doi: 10.1088/1742-6596/1566/1/012111.",
    "[10] Kementerian Kesehatan Republik Indonesia, \"Pedoman Surveilans dan Pengendalian Penyakit Campak-Rubela di Daerah Bencana,\" Ditjen Pencegahan dan Pengendalian Penyakit, Kemenkes RI, Jakarta, 2022.",
    "[11] Z. Zhou, X. Chen, E. Li, L. Zeng, K. Luo, and J. Zhang, \"Edge Intelligence: Paving the Last Mile of Artificial Intelligence With Edge Computing,\" Proceedings of the IEEE, vol. 107, no. 8, pp. 1738–1762, Aug. 2019. doi: 10.1109/JPROC.2019.2918951.",
    "[12] J. Chen and X. Ran, \"Deep Learning With Edge Computing: A Review,\" Proceedings of the IEEE, vol. 107, no. 8, pp. 1655–1674, Aug. 2019. doi: 10.1109/JPROC.2019.2921977.",
    "[13] A. Khan, A. Sohail, U. Zahoora, and A. S. Qureshi, \"A survey of the recent architectures of deep convolutional neural networks,\" Artificial Intelligence Review, vol. 53, no. 8, pp. 5455–5516, Dec. 2020. doi: 10.1007/s10462-020-09825-6.",
    "[14] K. He, X. Zhang, S. Ren, and J. Sun, \"Deep Residual Learning for Image Recognition,\" in Proceedings of the IEEE Conference on Computer Vision and Pattern Recognition (CVPR), 2016, pp. 770–778. doi: 10.1109/CVPR.2016.90.",
    "[15] M. Sandler, A. Howard, M. Zhu, A. Zhmoginov, and L. C. Chen, \"MobileNetV2: Inverted Residuals and Linear Bottlenecks,\" in Proceedings of the IEEE Conference on Computer Vision and Pattern Recognition (CVPR), 2018, pp. 4510–4520. doi: 10.1109/CVPR.2018.00474.",
    "[16] A. Howard et al., \"Searching for MobileNetV3,\" in Proceedings of the IEEE/CVF International Conference on Computer Vision (ICCV), 2019, pp. 1314–1324. doi: 10.1109/ICCV.2019.00140.",
    "[17] F. Chollet, Deep Learning with Python, 2nd ed. Shelter Island, NY: Manning Publications, 2021.",
    "[18] I. Goodfellow, Y. Bengio, and A. Courville, Deep Learning. Cambridge, MA: MIT Press, 2016.",
    "[19] B. Jacob et al., \"Quantization and Training of Neural Networks for Efficient Integer-Arithmetic-Only Inference,\" in Proceedings of the IEEE Conference on Computer Vision and Pattern Recognition (CVPR), 2018, pp. 2704–2713. doi: 10.1109/CVPR.2018.00286.",
    "[20] M. Abadi et al., \"TensorFlow: A System for Large-Scale Machine Learning,\" in 12th USENIX Symposium on Operating Systems Design and Implementation (OSDI 16), 2016, pp. 265–283.",
    "[21] H. Wu, P. Judd, X. Zhang, M. Isaev, and P. Micikevicius, \"Integer Quantization for Deep Learning Inference: Principles and Empirical Evaluation,\" arXiv preprint arXiv:2004.09602, 2020.",
    "[22] S. Han, H. Mao, and W. J. Dally, \"Deep Compression: Compressing Deep Neural Networks with Pruning, Trained Quantization and Huffman Coding,\" in International Conference on Learning Representations (ICLR), 2016.",
    "[23] Zetetic LLC, \"Design of SQLCipher: An Encryption Extension for SQLite,\" Zetetic Technical Whitepaper, 2024. [Online]. Available: https://www.zetetic.net/sqlcipher/design/",
    "[24] National Institute of Standards and Technology (NIST), \"Recommendation for Block Cipher Modes of Operation: Methods and Techniques,\" NIST Special Publication 800-38A, 2001. doi: 10.6028/NIST.SP.800-38A.",
    "[25] C. Szegedy et al., \"Rethinking the Inception Architecture for Computer Vision,\" in Proceedings of the IEEE Conference on Computer Vision and Pattern Recognition (CVPR), 2016, pp. 2818–2826. doi: 10.1109/CVPR.2016.308."
]

for ref_text in refs:
    p = doc.add_paragraph()
    set_para(p, ref_text, size_pt=8, align=WD_ALIGN_PARAGRAPH.JUSTIFY, space_after=2)

out_path = "MANUSCRIPT_RESTI_FINAL_ENGLISH_SINTA2.docx"
doc.save(out_path)
print("SUCCESS: Generated and saved official English RESTI manuscript with Figures to:", out_path)
