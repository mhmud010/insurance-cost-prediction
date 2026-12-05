# Medical Insurance Cost Prediction

I wanted to see what actually drives medical insurance charges and whether a simple model can predict them. This repo goes from the raw CSV to a small web app where you type in a customer's details and get an estimate.

Live demo: (add your Streamlit link here)

## What I found

- The raw file has 2,772 rows, but 1,435 of them are exact duplicates. After removing them 1,337 customers are left.
- Smoking is by far the biggest factor. The median charge is around 34k for smokers and 7k for non-smokers.
- Age pushes charges up in every group.
- BMI only matters for smokers. Smokers with BMI 30 or more pay about double. For non-smokers it makes almost no difference.
- Sex, region and number of children don't do much on their own.
- Most of the very high charges (136 of 139) come from smokers, so I kept them in. They are real cases, not errors.

## How the project is split

| Folder / file | What it does |
|---|---|
| `Notebooks/EDA.ipynb` | Cleaning (duplicates), distributions, charges vs each feature |
| `Notebooks/Feature-Engineering.ipynb` | Encoding, new features, train/test split, scaling |
| `Notebooks/Model.ipynb` | Model comparison, tuning, saving the best model |
| `SQL/Data.sql` | The same analysis written in SQL (SQLite) |
| `Dataset/` | Raw data, cleaned data, and the SQLite database |
| `Models/` | Saved model, scalers and feature list |
| `app/` | Streamlit app |

Run the notebooks in this order: EDA, Feature Engineering, Model.

## Features I added

- `smoker_bmi` and `smoker_obese`, so the model can see that BMI matters mostly for smokers
- BMI category (underweight, normal, overweight, obese)
- `has_children` and `family_size`

## Models

I compared Linear Regression, Ridge, Polynomial Ridge, Random Forest, Gradient Boosting and XGBoost, each one on the raw charges and on log(charges). Tuning was done with RandomizedSearchCV and 5-fold cross validation on the training set only. I picked the model by CV score and only looked at the test set at the end.

| Metric | Value |
|---|---|
| CV R² | about 0.85 |
| Test R² | about 0.92 |
| Test MAE | about 2,000 |

The test score is higher than the CV score, so I trust the CV number more. The top models were all within 0.001 of each other, which suggests the data itself limits how accurate any model can get. The final model is a degree 2 Ridge regression.

## Run the app

```
pip install -r requirements.txt
streamlit run app/app.py
```

## Limitations

It is a small public dataset with no medical history, so this is a learning project and not something to use for real pricing.

## Tools

Python, pandas, scikit-learn, XGBoost, SQLite, Streamlit, Plotly
