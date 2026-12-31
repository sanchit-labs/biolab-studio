"""Compatibility shim for older pip/setuptools bundled with macOS Python 3.9."""

from setuptools import find_packages, setup

setup(
    name="biolab-studio",
    version="0.1.0",
    description="A local-first desktop workbench for reproducible sequence analysis",
    package_dir={"": "src"},
    packages=find_packages("src"),
    python_requires=">=3.9",
    install_requires=["biopython>=1.81,<2", "matplotlib>=3.5,<4", "PySide6-Essentials>=6.5,<7"],
    extras_require={"dev": ["pytest>=7.4,<9", "ruff>=0.4,<1"]},
    entry_points={"console_scripts": ["biolab-studio=biolab_studio.main:main"]},
)
