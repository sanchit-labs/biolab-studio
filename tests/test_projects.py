from pathlib import Path

import pytest

from biolab_studio.bioinformatics.sequences import SequenceRecord
from biolab_studio.core.projects import (
    create_project,
    import_records,
    list_sequences,
    load_project,
    save_analysis,
)
from biolab_studio.reporting import export_project_report


def test_project_import_preserves_source_and_records(tmp_path: Path):
    source = tmp_path / "sample.fasta"
    source.write_text(">seq1 description\nACGT\n", encoding="utf-8")
    project = create_project(tmp_path / "project", "Example", objective="Test import")
    assert (
        import_records(project, source, [SequenceRecord("seq1", "seq1 description", "ACGT", "DNA")])
        == 1
    )
    rows = list_sequences(project)
    assert rows[0]["identifier"] == "seq1"
    assert (project / rows[0]["source_file"]).read_text() == source.read_text()
    assert load_project(project)["objective"] == "Test import"


def test_nonempty_project_folder_is_not_overwritten(tmp_path: Path):
    target = tmp_path / "occupied"
    target.mkdir()
    (target / "keep.txt").write_text("keep")
    with pytest.raises(FileExistsError):
        create_project(target, "no overwrite")
    assert (target / "keep.txt").exists()


def test_analysis_history_is_exported(tmp_path: Path):
    project = create_project(tmp_path / "project", "Report project")
    save_analysis(project, "demo", {"sequence": "ACGT"}, {"method": "test"}, {"value": 1})
    report = export_project_report(project, project / "reports" / "report.html")
    content = report.read_text(encoding="utf-8")
    assert "Report project" in content
    assert "demo" in content
    assert "method" in content
