# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

"""Standalone entry point for the role-based workflow UI."""

from pathlib import Path


page = Path(__file__).resolve().parent / "pages" / "9_Workflow.py"
exec(compile(page.read_text(encoding="utf-8"), str(page), "exec"))
