from pathlib import Path

import numpy as np
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import streamlit as st

from predict import load_artifacts, predict_charges

ROOT = Path(__file__).resolve().parent.parent
BLUE, ORANGE, NAVY, GRAY = "#2f6fed", "#f28e2b", "#1f2a44", "#8a93a6"
TEST_MAE = 2000  # from the Model notebook (about 2,043 on the test set)

st.set_page_config(page_title="Insurance Cost Predictor", page_icon="🏥", layout="wide")

# ------------------------------------------------------------------ style
st.markdown(
    """
<style>
    /* keep the light look even if the browser or Streamlit is in dark mode */
    .stApp {background: #f6f7fb;}
    .stApp :where(p, label, li, h1, h2, h3, h4, [data-testid="stWidgetLabel"] p,
                  [data-testid="stCaptionContainer"], [data-testid="stRadio"] div) {color: #1f2a44;}
    [data-testid="stHeader"] {background: transparent;}
    div[data-baseweb="input"], div[data-baseweb="input"] > div, div[data-baseweb="base-input"],
    div[data-baseweb="base-input"] input, div[data-baseweb="select"] > div,
    div[data-baseweb="select"] > div > div {background: #ffffff !important; color: #1f2a44 !important;}
    section[data-testid="stSidebar"] :where(h1, h2, h3, h4) {color: #1f2a44 !important;}
    [data-baseweb="input"], [data-baseweb="select"] > div {border: 1px solid #d9dce6 !important; border-radius: 8px;}
    [data-baseweb="input"] button {background: #ffffff !important; color: #1f2a44 !important;}
    .stTabs [data-baseweb="tab"] {color: #1f2a44;}
    .stApp {--primary-color: #2f6fed;}
    .block-container {padding-top: 2rem; max-width: 1200px;}
    #MainMenu, footer {visibility: hidden;}
    section[data-testid="stSidebar"] {background: #ffffff; border-right: 1px solid #e6e8ef;}
    .hero h1 {font-size: 2rem; margin: 0; color: #1f2a44;}
    .hero p {color: #8a93a6; margin: .25rem 0 1.5rem 0;}
    .card {background: #fff; border: 1px solid #e6e8ef; border-radius: 14px;
           padding: 1.1rem 1.3rem; height: 100%;}
    .card .label {font-size: .8rem; color: #8a93a6; text-transform: uppercase; letter-spacing: .04em;}
    .card .value {font-size: 2rem; font-weight: 700; color: #1f2a44; line-height: 1.2;}
    .card .sub {font-size: .85rem; color: #8a93a6;}
    .main-card {background: linear-gradient(135deg, #2f6fed, #5b8def); border: none;}
    .main-card .label, .main-card .sub {color: #dce6ff;}
    .main-card .value {color: #fff; font-size: 2.6rem;}
    .up {color: #d64545; font-weight: 600;} .down {color: #2e9e5b; font-weight: 600;}
    .stTabs [data-baseweb="tab-list"] {gap: 1.2rem;}
</style>
""",
    unsafe_allow_html=True,
)


def card(label, value, sub="", main=False):
    cls = "card main-card" if main else "card"
    return f'<div class="{cls}"><div class="label">{label}</div><div class="value">{value}</div><div class="sub">{sub}</div></div>'


def style(fig, height=330):
    fig.update_layout(
        height=height, margin=dict(l=10, r=10, t=45, b=40), paper_bgcolor="white", plot_bgcolor="white",
        font=dict(color=NAVY), title_font=dict(size=15), legend=dict(orientation="h", y=-0.28),
    )
    fig.update_xaxes(showgrid=False, automargin=True)
    fig.update_yaxes(gridcolor="#eef0f5", automargin=True)
    return fig


@st.cache_resource
def get_artifacts():
    return load_artifacts()


@st.cache_data
def get_data():
    return pd.read_csv(ROOT / "Dataset" / "cleaned_insurance.csv")


art, df = get_artifacts(), get_data()
avg_all = df.charges.mean()

# ------------------------------------------------------------------ sidebar
with st.sidebar:
    st.markdown("### Customer profile")
    age = st.slider("Age", 18, 64, 35)
    bmi = st.slider("BMI", 15.0, 54.0, 28.0, 0.1)
    children = st.number_input("Children", 0, 5, 0)
    sex = st.radio("Sex", ["female", "male"], horizontal=True)
    smoker = st.radio("Smoker", ["no", "yes"], horizontal=True)
    region = st.selectbox("Region", ["northeast", "northwest", "southeast", "southwest"])
    st.caption("The estimate updates as you change the inputs.")


def pred(**kw):
    base = dict(age=age, sex=sex, bmi=bmi, children=children, smoker=smoker, region=region)
    base.update(kw)
    return max(predict_charges(art, **base), 0.0)


estimate = pred()
other = "no" if smoker == "yes" else "yes"
estimate_other = pred(smoker=other)
vs_avg = (estimate / avg_all - 1) * 100

# ------------------------------------------------------------------ header
st.markdown(
    '<div class="hero"><h1>Medical Insurance Cost Predictor</h1>'
    "<p>Estimate yearly charges from a customer profile, and see what drives the number.</p></div>",
    unsafe_allow_html=True,
)

tab_pred, tab_data, tab_about = st.tabs(["Prediction", "Data insights", "About"])

# ------------------------------------------------------------------ prediction
with tab_pred:
    c1, c2, c3 = st.columns(3)
    c1.markdown(card("Estimated yearly charges", f"${estimate:,.0f}",
                     f"Likely range ${max(estimate - TEST_MAE, 0):,.0f} to ${estimate + TEST_MAE:,.0f}", main=True),
                unsafe_allow_html=True)
    cls = "up" if vs_avg > 0 else "down"
    c2.markdown(card("Compared with the average customer", f'<span class="{cls}">{vs_avg:+.0f}%</span>',
                     f"Average in the data: ${avg_all:,.0f}"), unsafe_allow_html=True)
    word = "non-smoker" if smoker == "yes" else "smoker"
    c3.markdown(card(f"Same profile as a {word}", f"${estimate_other:,.0f}",
                     f"Difference: {estimate_other - estimate:+,.0f}"), unsafe_allow_html=True)

    st.write("")
    left, right = st.columns(2)

    with left:
        peers = df[(df.smoker == smoker) & df.age.between(age - 7, age + 7)]
        fig = px.histogram(peers, x="charges", nbins=25, color_discrete_sequence=[ORANGE if smoker == "yes" else BLUE],
                           title=f"Where this estimate sits among {len(peers)} similar customers")
        fig.add_vline(x=estimate, line_color=NAVY, line_dash="dash",
                      annotation_text="estimate", annotation_position="top")
        fig.update_layout(bargap=0.05, xaxis_title="Charges ($)", yaxis_title="Customers")
        st.plotly_chart(style(fig), width="stretch", theme=None)

    with right:
        grid = np.linspace(16, 50, 35)
        fig = go.Figure()
        for s, color in (("no", BLUE), ("yes", ORANGE)):
            ys = [pred(bmi=float(b), smoker=s) for b in grid]
            fig.add_trace(go.Scatter(x=grid, y=ys, name=f"smoker: {s}", line=dict(color=color, width=3)))
        fig.add_trace(go.Scatter(x=[bmi], y=[estimate], mode="markers", name="this customer",
                                 marker=dict(color=NAVY, size=12, line=dict(color="white", width=2))))
        fig.add_vline(x=30, line_dash="dot", line_color=GRAY)
        fig.update_layout(title="How BMI changes the estimate (same age, region and family)",
                          xaxis_title="BMI", yaxis_title="Predicted charges ($)")
        st.plotly_chart(style(fig), width="stretch", theme=None)

    st.caption("The model was trained on a small public dataset. Treat the number as an estimate, "
               "not a price quote.")

# ------------------------------------------------------------------ data
with tab_data:
    k1, k2, k3, k4 = st.columns(4)
    k1.markdown(card("Customers", f"{len(df):,}", "after removing duplicates"), unsafe_allow_html=True)
    k2.markdown(card("Smokers", f"{(df.smoker == 'yes').mean() * 100:.0f}%", "of all customers"), unsafe_allow_html=True)
    k3.markdown(card("Avg smoker", f"${df[df.smoker == 'yes'].charges.mean():,.0f}"), unsafe_allow_html=True)
    k4.markdown(card("Avg non-smoker", f"${df[df.smoker == 'no'].charges.mean():,.0f}"), unsafe_allow_html=True)
    st.write("")

    a, b = st.columns(2)
    cmap = {"no": BLUE, "yes": ORANGE}
    a.plotly_chart(style(px.box(df, x="smoker", y="charges", color="smoker", color_discrete_map=cmap,
                                title="Smoking is the biggest factor").update_layout(showlegend=False)),
                   width="stretch", theme=None)
    b.plotly_chart(style(px.scatter(df, x="bmi", y="charges", color="smoker", color_discrete_map=cmap,
                                    opacity=.7, title="BMI matters mostly for smokers")),
                   width="stretch", theme=None)
    st.plotly_chart(style(px.scatter(df, x="age", y="charges", color="smoker", color_discrete_map=cmap,
                                     opacity=.7, title="Age raises charges in every group"), 360),
                    width="stretch", theme=None)

# ------------------------------------------------------------------ about
with tab_about:
    st.markdown(
        """
**Pipeline:** duplicate removal (2,772 to 1,337 rows), EDA, SQL analysis, feature engineering,
model comparison with 5-fold cross validation, this app.

**Features added:** smoker x BMI interaction, obese-smoker flag, BMI category, family size.

**Model:** degree 2 Ridge regression, picked by cross-validation score.

| Metric | Value |
|---|---|
| CV R2 | about 0.85 |
| Test R2 | about 0.92 |
| Test MAE | about $2,000 |

**Limitations:** small dataset, no medical history, no prediction intervals. The range shown
in the app is simply the estimate plus or minus the average test error.
"""
    )