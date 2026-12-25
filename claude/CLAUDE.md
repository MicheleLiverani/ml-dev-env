<!-- dev-env:start -->
## Python

- Use uv: `uv add`, `uv sync`, `uv run`. Never `pip install`.
- Ask before adding a dependency. Do not edit `uv.lock` by hand.
- Write type hints and NumPy docstrings.
- Before finishing, run `uv run ruff check`, `uv run ruff format`, `uv run ty check`
  and `uv run pytest`.

## Git

- Commit messages: one imperative line of at most 50 characters. Add a body only
  when the reason is not obvious.
<!-- dev-env:end -->
