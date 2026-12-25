---
name: numpy-docstrings
description: Write or review Python docstrings in NumPy style. Use when adding, changing or reviewing docstrings in Python code.
---

# NumPy docstrings

- Start with a one-line imperative summary that ends with a period.
- Document what the signature does not say: meaning, units, shapes, constraints.
- Use only the sections that apply, in this order: `Parameters`, `Returns` or
  `Yields`, `Raises`, `Notes`, `Examples`.
- List every parameter. Omit `Returns` when the function returns `None`.
- List under `Raises` only the exceptions the function itself raises.
- Keep types consistent with the type hints.

```python
def moving_average(values: list[float], window: int) -> list[float]:
    """Compute the simple moving average.

    Parameters
    ----------
    values : list[float]
        Samples in time order.
    window : int
        Number of samples per average. Must be at least 1.

    Returns
    -------
    list[float]
        One average per full window.

    Raises
    ------
    ValueError
        If `window` is less than 1.

    Examples
    --------
    >>> moving_average([1.0, 2.0, 3.0], window=2)
    [1.5, 2.5]
    """
    if window < 1:
        raise ValueError("window must be at least 1")
    return [
        sum(values[i : i + window]) / window for i in range(len(values) - window + 1)
    ]
```

Check with `uv run ruff check`.
