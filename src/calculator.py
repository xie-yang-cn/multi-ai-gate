"""Minimal business module for validating the CI gate pipeline."""


def add(left: int, right: int) -> int:
    """Return the sum of two integers."""
    return left + right


def divide(numerator: int, denominator: int) -> float:
    """Divide two integers, rejecting a zero denominator."""
    if denominator == 0:
        raise ValueError("denominator must not be zero")
    return numerator / denominator


def multiply(left: int, right: int) -> int:
    """Return the product of two integers."""
    return left * right


def triple(value: int) -> int:
    """Return three times an integer."""
    return value * 3


def quadruple(value: int) -> int:
    """Return four times an integer."""
    return value * 4


def quintuple(value: int) -> int:
    """Return five times an integer."""
    return value * 5


def sextuple(value: int) -> int:
    """Return six times an integer."""
    return value * 6


def septuple(value: int) -> int:
    """Return seven times an integer."""
    return value * 7
