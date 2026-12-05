"""Same steps as the Feature-Engineering notebook, for one new customer."""
from pathlib import Path
import joblib
import pandas as pd

MODELS = Path(__file__).resolve().parent.parent / "Models"


def load_artifacts():
    return {
        "model": joblib.load(MODELS / "best_model.pkl"),
        "scaler": joblib.load(MODELS / "scaler.pkl"),
        "scaler_extra": joblib.load(MODELS / "scaler_extra.pkl"),
        "columns": joblib.load(MODELS / "feature_columns.pkl"),
    }


def bmi_category(bmi):
    if bmi <= 18.5:
        return "Underweight"
    if bmi <= 25:
        return "Normal"
    if bmi <= 30:
        return "Overweight"
    return "Obese"


def predict_charges(art, age, sex, bmi, children, smoker, region):
    smoker_val = 1 if str(smoker).lower() == "yes" else 0
    cat = bmi_category(bmi)
    row = {
        "age": age,
        "sex": 1 if str(sex).lower() == "male" else 0,
        "bmi": bmi,
        "children": children,
        "smoker": smoker_val,
        "family_size": children + 1,
        "smoker_obese": int(smoker_val == 1 and bmi >= 30),
        "smoker_bmi": smoker_val * bmi,
        "has_children": int(children > 0),
    }
    for r in ["northwest", "southeast", "southwest"]:
        row[f"region_{r}"] = int(str(region).lower() == r)
    for c in ["Normal", "Overweight", "Obese"]:
        row[f"bmi_category_{c}"] = int(cat == c)

    X = pd.DataFrame([row])
    X[["age", "bmi", "children"]] = art["scaler"].transform(X[["age", "bmi", "children"]])
    X[["smoker_bmi", "family_size"]] = art["scaler_extra"].transform(X[["smoker_bmi", "family_size"]])
    X = X[art["columns"]]
    return float(art["model"].predict(X)[0])
