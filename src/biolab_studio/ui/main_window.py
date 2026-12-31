"""PySide6 desktop interface for local sequence research projects."""

from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

from PySide6.QtGui import QAction
from PySide6.QtWidgets import (
    QApplication,
    QDialog,
    QDialogButtonBox,
    QFileDialog,
    QFormLayout,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QListWidget,
    QMainWindow,
    QMessageBox,
    QPushButton,
    QSpinBox,
    QSplitter,
    QTableWidget,
    QTableWidgetItem,
    QTabWidget,
    QTextEdit,
    QVBoxLayout,
    QWidget,
)

from biolab_studio import __version__
from biolab_studio.bioinformatics.analysis import find_orfs, motif_hits, pairwise_alignment
from biolab_studio.bioinformatics.sequences import (
    SequenceRecord,
    nucleotide_stats,
    parse_sequences,
    protein_stats,
)
from biolab_studio.core.projects import (
    create_project,
    import_records,
    list_sequences,
    load_project,
    save_analysis,
)
from biolab_studio.reporting import export_project_report


class ProjectDialog(QDialog):
    def __init__(self, parent=None):
        super().__init__(parent)
        self.setWindowTitle("Create research project")
        self.name = QLineEdit("Untitled research project")
        self.description = QTextEdit()
        self.objective = QLineEdit()
        self.organism = QLineEdit()
        self.location = QLineEdit()
        browse = QPushButton("Choose folder…")
        browse.clicked.connect(self.choose_folder)
        location_row = QHBoxLayout()
        location_row.addWidget(self.location)
        location_row.addWidget(browse)
        form = QFormLayout()
        form.addRow("Project name", self.name)
        form.addRow("Description", self.description)
        form.addRow("Research objective", self.objective)
        form.addRow("Organism (optional)", self.organism)
        form.addRow("Project folder", location_row)
        buttons = QDialogButtonBox(QDialogButtonBox.StandardButton.Cancel)
        create = buttons.addButton("Create", QDialogButtonBox.ButtonRole.AcceptRole)
        create.clicked.connect(self.accept)
        buttons.rejected.connect(self.reject)
        layout = QVBoxLayout(self)
        layout.addLayout(form)
        layout.addWidget(buttons)

    def choose_folder(self):
        folder = QFileDialog.getExistingDirectory(self, "Choose parent folder")
        if folder:
            slug = "_".join(self.name.text().strip().split()) or "research_project"
            self.location.setText(str(Path(folder) / slug))


class MainWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.project: Path | None = None
        self.setWindowTitle(f"BioLab Studio {__version__}")
        self.resize(1180, 760)
        self.setMinimumSize(850, 560)
        self._build()
        self._style()

    def _build(self):
        root = QWidget()
        outer = QHBoxLayout(root)
        outer.setContentsMargins(0, 0, 0, 0)
        sidebar = QWidget()
        sidebar.setObjectName("sidebar")
        side = QVBoxLayout(sidebar)
        brand = QLabel("BioLab\nStudio")
        brand.setObjectName("brand")
        side.addWidget(brand)
        self.nav = QListWidget()
        for name in [
            "Dashboard",
            "Research Projects",
            "Sequence Analysis",
            "Sequence QC",
            "Sequence Alignment",
            "Database Explorer",
            "Gene & Protein Analysis (planned)",
            "Expression Data Analysis (planned)",
            "Visualization (planned)",
            "Reports",
            "Settings (planned)",
        ]:
            self.nav.addItem(name)
        side.addWidget(self.nav, 1)
        version = QLabel(f"Version {__version__}  •  Local-first")
        version.setObjectName("muted")
        side.addWidget(version)
        outer.addWidget(sidebar)

        self.tabs = QTabWidget()
        outer.addWidget(self.tabs, 1)
        self.dashboard = self._dashboard_page()
        self.tabs.addTab(self.dashboard, "Dashboard")
        self.sequence_page = self._sequence_page()
        self.tabs.addTab(self.sequence_page, "Sequence records")
        self.qc_page = self._qc_page()
        self.tabs.addTab(self.qc_page, "Sequence QC")
        self.orf_page = self._orf_page()
        self.tabs.addTab(self.orf_page, "ORF finder")
        self.align_page = self._align_page()
        self.tabs.addTab(self.align_page, "Pairwise alignment")
        self.motif_page = self._motif_page()
        self.tabs.addTab(self.motif_page, "Motif search")
        self.database_page = self._database_page()
        self.tabs.addTab(self.database_page, "Public databases")
        self.nav.currentRowChanged.connect(self._navigate)
        self.nav.setCurrentRow(0)
        self.setCentralWidget(root)
        create_action = QAction("New project", self)
        create_action.setShortcut("Ctrl+N")
        create_action.triggered.connect(self.new_project)
        open_action = QAction("Open project", self)
        open_action.setShortcut("Ctrl+O")
        open_action.triggered.connect(self.open_project)
        menu = self.menuBar().addMenu("Project")
        menu.addAction(create_action)
        menu.addAction(open_action)

    def _navigate(self, index: int):
        mapping = {0: 0, 1: 0, 2: 1, 3: 2, 4: 4, 5: 6, 6: 1, 7: 0, 8: 0, 9: 0, 10: 0}
        self.tabs.setCurrentIndex(mapping.get(index, 0))

    def _dashboard_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        title = QLabel("Research workbench")
        title.setObjectName("pageTitle")
        layout.addWidget(title)
        self.project_label = QLabel("No project open")
        self.project_label.setObjectName("subtitle")
        layout.addWidget(self.project_label)
        actions = QHBoxLayout()
        for text, handler in (
            ("Create project", self.new_project),
            ("Open project", self.open_project),
            ("Import sequence files", self.import_files),
            ("Export project report", self.export_report),
            ("Save QC figure", self.export_qc_figure),
        ):
            button = QPushButton(text)
            button.clicked.connect(handler)
            actions.addWidget(button)
        actions.addStretch()
        layout.addLayout(actions)
        self.summary = QLabel(
            "Create or open a project to begin.\n\nLocal analyses work offline. Database lookup requires internet access."
        )
        self.summary.setObjectName("card")
        self.summary.setWordWrap(True)
        layout.addWidget(self.summary)
        layout.addWidget(QLabel("Available external tools"))
        tools = ", ".join(
            f"{name}: {'available' if shutil.which(name) else 'not detected'}"
            for name in ("blastn", "blastp", "mafft")
        )
        layout.addWidget(QLabel(tools))
        layout.addStretch()
        return page

    def _sequence_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        bar = QHBoxLayout()
        self.search = QLineEdit()
        self.search.setPlaceholderText("Filter by identifier or description")
        self.search.textChanged.connect(self.refresh_sequences)
        import_button = QPushButton("Import files…")
        import_button.clicked.connect(self.import_files)
        export_button = QPushButton("Export selected as FASTA…")
        export_button.clicked.connect(self.export_fasta)
        bar.addWidget(self.search, 1)
        bar.addWidget(import_button)
        bar.addWidget(export_button)
        layout.addLayout(bar)
        splitter = QSplitter()
        self.sequence_table = QTableWidget(0, 4)
        self.sequence_table.setHorizontalHeaderLabels(
            ["Identifier", "Type", "Length (nt/aa)", "Source file"]
        )
        self.sequence_table.setSelectionBehavior(QTableWidget.SelectionBehavior.SelectRows)
        self.sequence_table.itemSelectionChanged.connect(self.show_selected_sequence)
        self.sequence_text = QTextEdit()
        self.sequence_text.setReadOnly(True)
        splitter.addWidget(self.sequence_table)
        splitter.addWidget(self.sequence_text)
        splitter.setSizes([650, 420])
        layout.addWidget(splitter, 1)
        self.sequence_summary = QLabel(
            "Import FASTA, FASTQ, GenBank, EMBL, or gzip-compressed files."
        )
        layout.addWidget(self.sequence_summary)
        return page

    def _orf_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        self.orf_input = QTextEdit()
        self.orf_input.setPlaceholderText("Paste a DNA sequence or select a sequence record first")
        self.orf_min = QSpinBox()
        self.orf_min.setRange(1, 100000)
        self.orf_min.setValue(30)
        bar = QHBoxLayout()
        bar.addWidget(QLabel("Minimum amino acids"))
        bar.addWidget(self.orf_min)
        run = QPushButton("Find ORFs in six frames")
        run.clicked.connect(self.run_orf)
        bar.addWidget(run)
        bar.addStretch()
        layout.addWidget(self.orf_input)
        layout.addLayout(bar)
        self.orf_output = QTextEdit()
        self.orf_output.setReadOnly(True)
        layout.addWidget(self.orf_output, 1)
        return page

    def _qc_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        title = QLabel("Sequence quality overview")
        title.setObjectName("pageTitle")
        layout.addWidget(title)
        layout.addWidget(
            QLabel(
                "FASTA/GenBank/EMBL records: length, GC and nucleotide composition. "
                "FASTQ quality metrics are available in the core API; this desktop page currently exports sequence-level plots."
            )
        )
        button = QPushButton("Save QC figure to project…")
        button.clicked.connect(self.export_qc_figure)
        layout.addWidget(button)
        self.qc_info = QTextEdit()
        self.qc_info.setReadOnly(True)
        layout.addWidget(self.qc_info, 1)
        return page

    def _align_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        self.align_a = QTextEdit()
        self.align_a.setPlaceholderText("First sequence")
        self.align_b = QTextEdit()
        self.align_b.setPlaceholderText("Second sequence")
        form = QHBoxLayout()
        form.addWidget(self.align_a)
        form.addWidget(self.align_b)
        layout.addLayout(form)
        run = QPushButton("Run global alignment")
        run.clicked.connect(self.run_alignment)
        layout.addWidget(run)
        self.align_output = QTextEdit()
        self.align_output.setReadOnly(True)
        layout.addWidget(self.align_output, 1)
        return page

    def _motif_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        self.motif_sequence = QTextEdit()
        self.motif_sequence.setPlaceholderText("Sequence to search")
        self.motif_query = QLineEdit()
        self.motif_query.setPlaceholderText("Exact motif (IUPAC ambiguity codes are not expanded)")
        run = QPushButton("Search exact motif and reverse complement")
        run.clicked.connect(self.run_motif)
        self.motif_output = QTextEdit()
        self.motif_output.setReadOnly(True)
        layout.addWidget(self.motif_sequence)
        layout.addWidget(self.motif_query)
        layout.addWidget(run)
        layout.addWidget(self.motif_output, 1)
        return page

    def _database_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        layout.addWidget(QLabel("Optional public database access (internet required)"))
        self.db_query = QLineEdit()
        self.db_query.setPlaceholderText("UniProt query, e.g. insulin AND organism_id:9606")
        search = QPushButton("Search UniProt")
        search.clicked.connect(self.run_uniprot)
        self.ncbi_id = QLineEdit()
        self.ncbi_id.setPlaceholderText("NCBI nucleotide/protein accession")
        fetch = QPushButton("Fetch NCBI GenBank record")
        fetch.clicked.connect(self.run_ncbi)
        self.db_output = QTextEdit()
        self.db_output.setReadOnly(True)
        layout.addWidget(self.db_query)
        layout.addWidget(search)
        layout.addWidget(self.ncbi_id)
        layout.addWidget(fetch)
        layout.addWidget(self.db_output, 1)
        return page

    def new_project(self):
        dialog = ProjectDialog(self)
        if dialog.exec() != QDialog.DialogCode.Accepted:
            return
        try:
            root = create_project(
                dialog.location.text(),
                dialog.name.text().strip(),
                dialog.description.toPlainText().strip(),
                dialog.objective.text().strip(),
                dialog.organism.text().strip(),
            )
            self.set_project(root)
        except Exception as exc:
            self.error(str(exc))

    def open_project(self):
        folder = QFileDialog.getExistingDirectory(self, "Open BioLab Studio project")
        if not folder:
            return
        try:
            load_project(folder)
            self.set_project(Path(folder))
        except Exception as exc:
            self.error(str(exc))

    def set_project(self, root: Path):
        self.project = root
        metadata = load_project(root)
        self.project_label.setText(f"{metadata['name']}  —  {root}")
        self.refresh_sequences()

    def import_files(self):
        if not self.project:
            self.error("Create or open a project before importing data.")
            return
        paths, _ = QFileDialog.getOpenFileNames(
            self,
            "Import biological sequences",
            "",
            "Sequence files (*.fa *.fasta *.fna *.faa *.fq *.fastq *.gb *.gbk *.genbank *.embl *.gz);;All files (*)",
        )
        reports = []
        for filename in paths:
            try:
                records, fmt = parse_sequences(filename)
                import_records(self.project, filename, records)
                reports.append(
                    f"Imported {len(records)} records from {Path(filename).name} ({fmt})"
                )
            except Exception as exc:
                reports.append(f"FAILED {Path(filename).name}: {exc}")
        if reports:
            QMessageBox.information(self, "Import summary", "\n".join(reports))
            self.refresh_sequences()

    def refresh_sequences(self):
        self.sequence_table.setRowCount(0)
        if not self.project:
            return
        records = list_sequences(
            self.project, self.search.text() if hasattr(self, "search") else ""
        )
        for record in records:
            row = self.sequence_table.rowCount()
            self.sequence_table.insertRow(row)
            for col, value in enumerate(
                (
                    record["identifier"],
                    record["molecule_type"],
                    len(record["sequence"]),
                    record["source_file"],
                )
            ):
                self.sequence_table.setItem(row, col, QTableWidgetItem(str(value)))
        self.sequence_table.resizeColumnsToContents()
        self.sequence_summary.setText(f"{len(records)} sequence records shown")
        if hasattr(self, "qc_info"):
            nucleotides = [r for r in records if r["molecule_type"] in {"DNA", "RNA"}]
            proteins = [r for r in records if r["molecule_type"] == "PROTEIN"]
            self.qc_info.setPlainText(
                f"Records: {len(records)}\nNucleotide records: {len(nucleotides)}\n"
                f"Protein records: {len(proteins)}\n\n"
                "Per-record GC percentage and ambiguous-symbol counts are shown when a record is selected."
            )
        self.summary.setText(
            f"Project: {load_project(self.project)['name']}\n"
            f"Sequence records: {len(list_sequences(self.project))}\n"
            f"Folder: {self.project}\n\nImported source files are preserved under input/sequences."
        )

    def selected_record(self):
        rows = self.sequence_table.selectionModel().selectedRows()
        if not rows or not self.project:
            return None
        row = rows[0].row()
        identifier = self.sequence_table.item(row, 0).text()
        return next(
            (r for r in list_sequences(self.project) if r["identifier"] == identifier), None
        )

    def show_selected_sequence(self):
        record = self.selected_record()
        if not record:
            return
        self.sequence_text.setPlainText(record["sequence"])
        stats = (
            nucleotide_stats(record["sequence"])
            if record["molecule_type"] in {"DNA", "RNA"}
            else protein_stats(record["sequence"])
        )
        self.sequence_summary.setText(
            f"{record['identifier']} • {record['molecule_type']} • "
            f"length {stats['length']} • {json.dumps(stats, ensure_ascii=False)}"
        )
        self.orf_input.setPlainText(
            record["sequence"] if record["molecule_type"] in {"DNA", "RNA"} else ""
        )
        self.motif_sequence.setPlainText(record["sequence"])

    def export_fasta(self):
        record = self.selected_record()
        if not record:
            self.error("Select a sequence record to export.")
            return
        path, _ = QFileDialog.getSaveFileName(
            self,
            "Export selected sequence",
            record["identifier"] + ".fasta",
            "FASTA (*.fasta *.fa)",
        )
        if path:
            Path(path).write_text(
                f">{record['identifier']} {record['description']}\n{record['sequence']}\n",
                encoding="utf-8",
            )

    def run_orf(self):
        sequence = "".join(self.orf_input.toPlainText().split()).upper()
        try:
            found = find_orfs(sequence, self.orf_min.value())
            result = [o.__dict__ for o in found]
            self.orf_output.setPlainText(
                json.dumps(result, indent=2) if result else "No ORFs met the minimum length."
            )
            self.store(
                "six_frame_orf",
                {"length": len(sequence)},
                {"minimum_aa": self.orf_min.value()},
                {"orfs": result},
            )
        except Exception as exc:
            self.error(str(exc))

    def run_alignment(self):
        try:
            result = pairwise_alignment(
                "".join(self.align_a.toPlainText().split()),
                "".join(self.align_b.toPlainText().split()),
            )
            self.align_output.setPlainText(json.dumps(result, indent=2))
            self.store(
                "pairwise_alignment",
                {
                    "sequence_a_length": len(self.align_a.toPlainText().split()),
                    "sequence_b_length": len(self.align_b.toPlainText().split()),
                },
                {},
                result,
            )
        except Exception as exc:
            self.error(str(exc))

    def run_motif(self):
        try:
            result = motif_hits(
                "".join(self.motif_sequence.toPlainText().split()),
                self.motif_query.text(),
                reverse_complement=True,
            )
            self.motif_output.setPlainText(
                json.dumps(result, indent=2) if result else "No exact matches found."
            )
            self.store(
                "exact_motif_search",
                {"sequence_length": len(self.motif_sequence.toPlainText().split())},
                {"motif": self.motif_query.text(), "reverse_complement": True},
                {"hits": result},
            )
        except Exception as exc:
            self.error(str(exc))

    def run_uniprot(self):
        try:
            from biolab_studio.databases.public import uniprot_search

            result = uniprot_search(
                self.db_query.text(),
                cache_database=self.project / "project.sqlite" if self.project else None,
            )
            self.db_output.setPlainText(json.dumps(result, indent=2, ensure_ascii=False))
        except Exception as exc:
            self.error(str(exc))

    def run_ncbi(self):
        try:
            from biolab_studio.databases.public import ncbi_fetch

            result = ncbi_fetch(
                self.ncbi_id.text().strip(),
                cache_database=self.project / "project.sqlite" if self.project else None,
            )
            self.db_output.setPlainText(json.dumps(result, indent=2, ensure_ascii=False))
        except Exception as exc:
            self.error(str(exc))

    def export_report(self):
        if not self.project:
            self.error("Create or open a project before exporting a report.")
            return
        suggested = self.project / "reports" / "project_report.html"
        path, _ = QFileDialog.getSaveFileName(
            self, "Export project report", str(suggested), "HTML report (*.html)"
        )
        if path:
            try:
                export_project_report(self.project, path)
                QMessageBox.information(self, "Report exported", f"Saved report to {path}")
            except Exception as exc:
                self.error(str(exc))

    def export_qc_figure(self):
        from biolab_studio.visualization import save_sequence_qc

        if not self.project:
            self.error("Create or open a project before exporting a figure.")
            return
        records = [
            SequenceRecord(r["identifier"], r["description"], r["sequence"], r["molecule_type"])
            for r in list_sequences(self.project)
        ]
        if not records:
            self.error("Import sequence records before exporting a QC figure.")
            return
        suggested = self.project / "figures" / "sequence_qc.png"
        path, _ = QFileDialog.getSaveFileName(
            self, "Save sequence QC figure", str(suggested), "PNG image (*.png)"
        )
        if path:
            try:
                save_sequence_qc(records, path)
                QMessageBox.information(self, "Figure saved", f"Saved QC figure to {path}")
            except Exception as exc:
                self.error(str(exc))

    def store(self, kind, inputs, parameters, result):
        if self.project:
            save_analysis(self.project, kind, inputs, parameters, result)

    def error(self, message):
        QMessageBox.warning(self, "BioLab Studio", message)

    def _style(self):
        self.setStyleSheet("""
            QWidget { background: #f5f7fb; color: #1c2a3a; font-size: 13px; }
            #sidebar { background: #132238; min-width: 205px; max-width: 225px; }
            #sidebar QLabel { color: #c8d4e4; padding: 8px; }
            #brand { color: white; font-size: 23px; font-weight: 700; padding: 20px 14px; }
            #muted { color: #91a3ba; font-size: 11px; }
            #sidebar QListWidget { background: transparent; border: 0; color: #d7e1ee; outline: 0; }
            #sidebar QListWidget::item { padding: 10px 13px; margin: 2px 8px; border-radius: 6px; }
            #sidebar QListWidget::item:selected { background: #284a70; color: white; }
            #pageTitle { font-size: 27px; font-weight: 650; padding-top: 10px; }
            #subtitle { color: #60758b; }
            #card { background: white; border: 1px solid #dce4ee; border-radius: 8px; padding: 20px; min-height: 90px; }
            QPushButton { background: #1769aa; color: white; border: 0; padding: 8px 13px; border-radius: 5px; }
            QPushButton:hover { background: #12588f; }
            QLineEdit, QTextEdit, QTableWidget { background: white; border: 1px solid #d5deea; border-radius: 4px; padding: 6px; }
            QTabWidget::pane { border: 0; }
            QTabBar::tab { padding: 9px 13px; }
        """)


def run():
    app = QApplication.instance() or QApplication(sys.argv)
    app.setApplicationName("BioLab Studio")
    window = MainWindow()
    window.show()
    sys.exit(app.exec())
