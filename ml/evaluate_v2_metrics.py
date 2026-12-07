# Paste this into a NEW cell in the same Kaggle notebook, directly after the
# cell that computed `test_loss, test_acc = model.evaluate(test_ds)`
# (notebookfc4dba3c26.ipynb, cell 48/54) — it depends on `model`, `test_ds`,
# and `class_names` already being in memory from that notebook, exactly as
# they are at that point. Do not run it in a fresh session without first
# re-running the cells that build those three objects.
#
# Produces, all from the SAME held-out test set used for the existing
# 87.39% test-accuracy figure:
#   - per-class precision / recall / F1 (classification_report)
#   - full confusion matrix (saved as .npy + a rendered .png — 71 classes is
#     too large to read meaningfully printed to console)
#   - Top-3 accuracy
#   - Cohen's Kappa, Matthews Correlation Coefficient
#   - ROC-AUC (macro + micro, one-vs-rest)
#   - Expected Calibration Error (ECE) — are the confidence scores
#     trustworthy as probabilities, or just a relative ranking?
#   - a full FAR/FRR threshold sweep for the open-set "Unknown Disease"
#     rejection behaviour, with the currently-deployed 0.65 threshold
#     called out explicitly
#
# Nothing here is estimated or approximated — every number comes from one
# single pass over the real test set, with predictions and true labels
# collected together in the same loop so they can never be misaligned by
# tf.data's default shuffling.

import csv
import numpy as np
from sklearn.metrics import (
    classification_report,
    confusion_matrix,
    roc_auc_score,
    cohen_kappa_score,
    matthews_corrcoef,
    top_k_accuracy_score,
)
from sklearn.preprocessing import label_binarize

# ---------------------------------------------------------------------------
# One aligned pass over the test set: true labels + predicted probabilities
# collected together, so order can never drift between the two.
# ---------------------------------------------------------------------------
y_true = []
y_pred_probs = []
for images, labels in test_ds:
    probs = model.predict(images, verbose=0)
    y_pred_probs.append(probs)
    y_true.append(labels.numpy())
y_true = np.concatenate(y_true)
y_pred_probs = np.concatenate(y_pred_probs)
y_pred = np.argmax(y_pred_probs, axis=1)

print(f"Evaluated on {len(y_true)} test images across {len(class_names)} classes\n")

# ---------------------------------------------------------------------------
# 1. Per-class precision / recall / F1
# ---------------------------------------------------------------------------
report = classification_report(
    y_true, y_pred, target_names=class_names, digits=3, zero_division=0
)
print(report)
with open("classification_report_v2.txt", "w") as f:
    f.write(report)
print("Saved: classification_report_v2.txt\n")

# ---------------------------------------------------------------------------
# 2. Confusion matrix (71x71 — saved, not printed)
# ---------------------------------------------------------------------------
cm = confusion_matrix(y_true, y_pred)
np.save("confusion_matrix_v2.npy", cm)

import matplotlib.pyplot as plt

fig, ax = plt.subplots(figsize=(20, 20))
ax.imshow(cm, cmap="Blues")
ax.set_xticks(range(len(class_names)))
ax.set_xticklabels(class_names, rotation=90, fontsize=5)
ax.set_yticks(range(len(class_names)))
ax.set_yticklabels(class_names, fontsize=5)
ax.set_xlabel("Predicted")
ax.set_ylabel("True")
ax.set_title("Confusion Matrix — v2 Model (test set)")
plt.tight_layout()
plt.savefig("confusion_matrix_v2.png", dpi=150)
plt.show()
print("Saved: confusion_matrix_v2.png\n")

# ---------------------------------------------------------------------------
# 3. Top-3 accuracy
# ---------------------------------------------------------------------------
top3_acc = top_k_accuracy_score(
    y_true, y_pred_probs, k=3, labels=range(len(class_names))
)
print(f"Top-3 accuracy: {top3_acc:.4f}")

# ---------------------------------------------------------------------------
# 4. Cohen's Kappa + Matthews Correlation Coefficient
# ---------------------------------------------------------------------------
kappa = cohen_kappa_score(y_true, y_pred)
mcc = matthews_corrcoef(y_true, y_pred)
print(f"Cohen's Kappa: {kappa:.4f}")
print(f"Matthews Correlation Coefficient: {mcc:.4f}")

# ---------------------------------------------------------------------------
# 5. ROC-AUC (one-vs-rest, macro + micro)
# ---------------------------------------------------------------------------
y_true_bin = label_binarize(y_true, classes=range(len(class_names)))
try:
    auc_macro = roc_auc_score(y_true_bin, y_pred_probs, average="macro", multi_class="ovr")
    auc_micro = roc_auc_score(y_true_bin, y_pred_probs, average="micro", multi_class="ovr")
    print(f"ROC-AUC (macro): {auc_macro:.4f}")
    print(f"ROC-AUC (micro): {auc_micro:.4f}")
except ValueError as e:
    print(f"ROC-AUC could not be computed: {e}")

# ---------------------------------------------------------------------------
# 6. Expected Calibration Error (ECE) — are confidence scores trustworthy?
# ---------------------------------------------------------------------------
def expected_calibration_error(y_true, y_pred_probs, n_bins=10):
    confidences = np.max(y_pred_probs, axis=1)
    predictions = np.argmax(y_pred_probs, axis=1)
    accuracies = predictions == y_true
    bin_edges = np.linspace(0, 1, n_bins + 1)
    ece = 0.0
    for i in range(n_bins):
        lo, hi = bin_edges[i], bin_edges[i + 1]
        mask = (confidences > lo) & (confidences <= hi)
        if mask.sum() > 0:
            bin_acc = accuracies[mask].mean()
            bin_conf = confidences[mask].mean()
            ece += (mask.sum() / len(y_true)) * abs(bin_acc - bin_conf)
    return ece

ece = expected_calibration_error(y_true, y_pred_probs)
print(f"Expected Calibration Error (ECE): {ece:.4f}")

# ---------------------------------------------------------------------------
# 7. FAR / FRR sweep for the open-set "Unknown Disease" rejection class
#    FAR = an out-of-scope test image confidently given a specific wrong
#          disease label instead of being rejected as Unknown.
#    FRR = a real, in-scope disease test image wrongly rejected as Unknown.
#    Mirrors the same methodology already used to pick the deployed 0.65
#    threshold for the earlier model version, applied here to THIS model's
#    actual test-set predictions.
# ---------------------------------------------------------------------------
unknown_idx = class_names.index("Unknown Disease")
is_true_unknown = y_true == unknown_idx
is_true_known = ~is_true_unknown

top_conf = np.max(y_pred_probs, axis=1)
top_pred = np.argmax(y_pred_probs, axis=1)

print("\n--- FAR / FRR sweep ---")
print(f"{'Threshold':>10} {'FAR':>8} {'FRR':>8}")
sweep_results = []
for threshold in np.arange(0.0, 1.01, 0.05):
    accepted_as_specific = (top_conf >= threshold) & (top_pred != unknown_idx)
    far = (accepted_as_specific & is_true_unknown).sum() / max(is_true_unknown.sum(), 1)
    frr = ((~accepted_as_specific) & is_true_known).sum() / max(is_true_known.sum(), 1)
    sweep_results.append((round(float(threshold), 2), float(far), float(frr)))
    print(f"{threshold:10.2f} {far:8.3f} {frr:8.3f}")

with open("far_frr_sweep_v2.csv", "w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(["threshold", "FAR", "FRR"])
    writer.writerows(sweep_results)
print("\nSaved: far_frr_sweep_v2.csv")

deployed = [r for r in sweep_results if abs(r[0] - 0.65) < 0.001]
if deployed:
    t, far, frr = deployed[0]
    print(f"\nAt the deployed threshold (0.65): FAR={far:.3f}, FRR={frr:.3f}")
