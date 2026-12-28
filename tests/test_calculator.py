"""Tests for the minimal business module."""

import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))  # noqa: E402

from src.calculator import (  # noqa: E402
    add, divide, multiply, quadruple, quintuple, septuple, sextuple, triple,
)


def test_add():
    assert add(2, 3) == 5
    assert add(-1, 1) == 0


def test_divide():
    assert divide(6, 3) == 2.0
    assert divide(5, 2) == 2.5


def test_divide_by_zero():
    with pytest.raises(ValueError):
        divide(1, 0)


def test_multiply():
    assert multiply(3, 4) == 12
    assert multiply(-3, 4) == -12
    assert multiply(0, 7) == 0


def test_triple():
    assert triple(2) == 6
    assert triple(-3) == -9


def test_quadruple():
    assert quadruple(2) == 8
    assert quadruple(0) == 0
    assert quadruple(-3) == -12


def test_quintuple():
    assert quintuple(2) == 10
    assert quintuple(0) == 0
    assert quintuple(-3) == -15


def test_sextuple():
    assert sextuple(2) == 12
    assert sextuple(0) == 0
    assert sextuple(-3) == -18


def test_septuple():
    assert septuple(2) == 14
    assert septuple(0) == 0
    assert septuple(-3) < 0
