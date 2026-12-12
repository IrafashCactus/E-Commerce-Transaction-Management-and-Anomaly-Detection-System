# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

import hmac
import os

import streamlit as st
import oracledb

from workflow_db import (
    call_procedure,
    fetch_cursor,
    fetch_dataframe,
    fetch_scalar,
)


st.set_page_config(
    page_title="Order Workflow",
    page_icon="🔄",
    layout="wide",
)
st.title("🔄 Order-to-Delivery Workflow")
st.caption(
    "Role-gated workflow actions are enforced by ORDER_OWNER.WORKFLOW_PKG."
)

users = fetch_dataframe(
    """
    SELECT username, role_code
    FROM vw_workflow_users
    WHERE active_flag = 'Y'
    ORDER BY role_code, username
    """
)

password_env = {
    "user_clerk": "WORKFLOW_PASS_USER_CLERK",
    "user_reviewer": "WORKFLOW_PASS_USER_REVIEWER",
    "user_delivery": "WORKFLOW_PASS_USER_DELIVERY",
    "user_manager": "WORKFLOW_PASS_USER_MANAGER",
}

if "workflow_username" not in st.session_state:
    st.sidebar.subheader("Sign in")
    login_username = st.sidebar.selectbox(
        "Username", list(password_env),
        format_func=lambda username: f"{username} ({username.removeprefix('user_')})",
    )
    login_password = st.sidebar.text_input("Password", type="password")
    if st.sidebar.button("Sign in", type="primary"):
        expected = os.getenv(password_env[login_username])
        if expected and hmac.compare_digest(login_password, expected):
            st.session_state.workflow_username = login_username
            st.rerun()
        if not expected:
            st.sidebar.error(
                f"Password is not configured. Set {password_env[login_username]}."
            )
        else:
            st.sidebar.error("Incorrect username or password.")
    st.info("Sign in with your workflow account to continue.")
    st.stop()

signed_in_user = st.session_state.workflow_username
signed_in_role = users.loc[
    users["USERNAME"] == signed_in_user,
    "ROLE_CODE",
].iloc[0]
st.sidebar.success(f"Signed in: **{signed_in_user}**")
if st.sidebar.button("Sign out"):
    del st.session_state.workflow_username
    st.rerun()

actor = signed_in_user
if st.sidebar.checkbox("Run as automated SYSTEM actor (demo)"):
    actor = "SYSTEM"

actor_role = users.loc[
    users["USERNAME"] == actor,
    "ROLE_CODE",
].iloc[0]

wrong_role_actor = (
    "user_reviewer" if signed_in_user == "user_clerk" else signed_in_user
)
wrong_role_role = users.loc[
    users["USERNAME"] == wrong_role_actor,
    "ROLE_CODE",
].iloc[0]
if signed_in_user == "user_clerk":
    wrong_role_explanation = (
        "CLERK is authorized for START_CASE, so this negative test uses "
        "user_reviewer (REVIEWER) instead."
    )
else:
    wrong_role_explanation = (
        f"This test uses the signed-in actor {signed_in_user} "
        f"({wrong_role_role}) against the CLERK-only START_CASE action."
    )

st.sidebar.info(f"Selected role: **{actor_role}**")

with st.sidebar.expander("Security demonstration"):
    st.caption(
        wrong_role_explanation
    )
    payload = st.text_input(
        "Order lookup input",
        value="' OR 1=1 --",
    )
    if st.button("Test SQL injection"):
        match_count = fetch_scalar(
            """
            SELECT workflow_pkg.fn_order_exists(:payload)
            FROM dual
            """,
            {"payload": payload},
        )
        if match_count == 0:
            st.success("Injection payload treated as literal; no rows matched.")
        else:
            st.error("Unexpected match.")

    if st.button(f"Test {wrong_role_role} denial on clerk-only action"):
        try:
            call_procedure(
                "WORKFLOW_PKG.START_CASE",
                [wrong_role_actor, "NO_ORDER", "Wrong-role demo"],
            )
            st.error("The wrong-role action unexpectedly succeeded.")
        except Exception as error:
            error_info = error.args[0] if getattr(error, "args", ()) else error
            oracle_message = getattr(error_info, "message", str(error_info))
            oracle_message = str(oracle_message).split("ORA-06512:", 1)[0].strip()
            if oracle_message.startswith("ORA-20082:"):
                if signed_in_user == "user_clerk":
                    st.success(
                        "Expected denial: this test deliberately used "
                        "REVIEWER; your signed-in CLERK account is authorized."
                    )
                else:
                    st.success(
                        f"Expected denial: {wrong_role_role} cannot start cases. "
                        "START_CASE requires CLERK."
                    )
            else:
                st.error("Could not confirm the expected role denial.")
                st.caption(oracle_message.splitlines()[0])

if signed_in_role == "CLERK" and actor_role == "CLERK":
    st.subheader("Create workflow case")
    orders = fetch_cursor(
        "WORKFLOW_PKG.GET_SOURCE_ORDERS",
        [actor],
    )
    order_id = st.selectbox(
        "Existing source order",
        orders["ORDER_ID"].tolist(),
    )
    details = st.text_area("Case details")

    if st.button("Start workflow", type="primary"):
        try:
            call_procedure(
                "WORKFLOW_PKG.START_CASE",
                [actor, order_id, details or None],
            )
            st.success("Workflow case created.")
            st.rerun()
        except oracledb.DatabaseError as error:
            error_info = error.args[0] if error.args else error
            oracle_message = " ".join(
                (
                    str(getattr(error_info, "message", error_info)),
                    str(error),
                )
            )
            if "ORA-20086" in oracle_message:
                st.error("This order is already in the workflow system.")
            else:
                st.error("Could not start the workflow case. Please try again.")

cases = fetch_dataframe(
    """
    SELECT case_id, case_reference, source_order_id, current_state,
           anomaly_count, resolution_count, state_changed_at
    FROM vw_workflow_case_summary
    ORDER BY case_id DESC
    FETCH FIRST 100 ROWS ONLY
    """
)

if cases.empty:
    st.info("No workflow cases are available.")
    st.stop()

st.subheader("Workflow cases by status")
st.caption("Recent cases are grouped by their current workflow status.")

closed_states = {"CLOSED", "REJECTED"}
active_cases = cases[~cases["CURRENT_STATE"].isin(closed_states)]
closed_cases = cases[cases["CURRENT_STATE"].isin(closed_states)]

status_tabs = st.tabs(["Active work", "Closed and rejected"])
with status_tabs[0]:
    if active_cases.empty:
        st.info("No active workflow cases.")
    else:
        for state, state_cases in active_cases.groupby("CURRENT_STATE", sort=False):
            with st.expander(f"{state} ({len(state_cases)})", expanded=True):
                st.dataframe(state_cases, use_container_width=True, hide_index=True)
with status_tabs[1]:
    if closed_cases.empty:
        st.info("No closed or rejected workflow cases.")
    else:
        for state in ("CLOSED", "REJECTED"):
            state_cases = closed_cases[closed_cases["CURRENT_STATE"] == state]
            with st.expander(f"{state} ({len(state_cases)})", expanded=True):
                if state_cases.empty:
                    st.caption(f"No {state.lower()} cases.")
                else:
                    st.dataframe(state_cases, use_container_width=True, hide_index=True)

action_states_by_role = {
    "SYSTEM": {"VALIDATION"},
    "REVIEWER": {"ANOMALY_REVIEW", "DECISION"},
    "DELIVERY": {"DELIVERY"},
    "MANAGER": {"CLOSEOUT"},
}
action_states = action_states_by_role.get(actor_role, set())
eligible_cases = cases[cases["CURRENT_STATE"].isin(action_states)]
default_case_index = 0
if not eligible_cases.empty:
    default_case_index = cases.index.get_loc(eligible_cases.index[0])

case_id = st.selectbox(
    "Case",
    cases["CASE_ID"].tolist(),
    index=default_case_index,
    format_func=lambda value: (
        f"{value} — "
        f"{cases.loc[cases['CASE_ID'] == value, 'CASE_REFERENCE'].iloc[0]} "
        f"({cases.loc[cases['CASE_ID'] == value, 'CURRENT_STATE'].iloc[0]})"
    ),
)

current_state = cases.loc[
    cases["CASE_ID"] == case_id,
    "CURRENT_STATE",
].iloc[0]

st.caption(f"Current state: **{current_state}**")
if current_state == "CLOSED":
    st.info("This case is closed. Select an active case or start a new case above.")

history = fetch_dataframe(
    """
    SELECT from_state, to_state, action_code, actor_username,
           actor_role, event_ts, details
    FROM vw_workflow_history
    WHERE case_id = :case_id
    ORDER BY state_id
    """,
    {"case_id": case_id},
)
st.table(history)

anomalies = fetch_dataframe(
    """
    SELECT anomaly_id, rule_code, severity, category, details,
           detected_at, resolution, resolution_note, resolved_at
    FROM vw_workflow_anomalies
    WHERE case_id = :case_id
    ORDER BY anomaly_id
    """,
    {"case_id": case_id},
)

if not anomalies.empty:
    st.subheader("Anomalies")
    st.table(anomalies)

if actor_role == "SYSTEM" and current_state == "VALIDATION":
    if st.button("Run automatic validation", type="primary"):
        try:
            call_procedure(
                "WORKFLOW_PKG.RUN_VALIDATION",
                [actor, int(case_id)],
            )
            st.success("Validation completed.")
            st.rerun()
        except Exception as error:
            st.error("Validation denied.")
            st.exception(error)

if (
    signed_in_role == "REVIEWER"
    and actor_role == "REVIEWER"
    and current_state == "ANOMALY_REVIEW"
):
    unresolved = anomalies[
        anomalies["RESOLUTION"].isna()
    ]
    if not unresolved.empty:
        anomaly_id = st.selectbox(
            "Unresolved anomaly",
            unresolved["ANOMALY_ID"].tolist(),
        )
        resolution = st.selectbox(
            "Resolution",
            ["RESOLVED", "ESCALATED", "REJECTED"],
        )
        note = st.text_area("Resolution note")
        if st.button("Resolve anomaly", type="primary"):
            try:
                call_procedure(
                    "WORKFLOW_PKG.RESOLVE_ANOMALY",
                    [actor, int(anomaly_id), resolution, note],
                )
                st.success("Anomaly resolution recorded.")
                st.rerun()
            except Exception as error:
                st.error("Resolution denied.")
                st.exception(error)

if (
    signed_in_role == "REVIEWER"
    and actor_role == "REVIEWER"
    and current_state == "DECISION"
):
    decision = st.selectbox(
        "Reviewer decision",
        ["APPROVE", "REJECT", "ESCALATE"],
    )
    if st.button("Submit decision", type="primary"):
        try:
            call_procedure(
                "WORKFLOW_PKG.REVIEW_DECISION",
                [actor, int(case_id), decision],
            )
            st.success("Decision recorded.")
            st.rerun()
        except Exception as error:
            st.error("Decision denied.")
            st.exception(error)

if (
    signed_in_role == "DELIVERY"
    and actor_role == "DELIVERY"
    and current_state == "DELIVERY"
):
    note = st.text_area("Delivery confirmation")
    if st.button("Confirm delivery", type="primary"):
        try:
            call_procedure(
                "WORKFLOW_PKG.DELIVERY_EXECUTE",
                [actor, int(case_id), note],
            )
            st.success("Delivery confirmed.")
            st.rerun()
        except Exception as error:
            st.error("Delivery action denied.")
            st.exception(error)

if (
    signed_in_role == "MANAGER"
    and actor_role == "MANAGER"
    and current_state == "CLOSEOUT"
):
    decision = st.selectbox(
        "Manager decision",
        ["APPROVED", "REJECTED"],
    )
    comments = st.text_area("Close-out comments")
    if st.button("Submit close-out", type="primary"):
        try:
            call_procedure(
                "WORKFLOW_PKG.MANAGER_CLOSEOUT",
                [actor, int(case_id), decision, comments],
            )
            st.success("Close-out recorded.")
            st.rerun()
        except Exception as error:
            st.error("Close-out denied.")
            st.exception(error)
