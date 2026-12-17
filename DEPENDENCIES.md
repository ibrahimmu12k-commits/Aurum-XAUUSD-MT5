# Tool assessment

The reproducible target is Linux x86-64, glibc >=2.28, CPython 3.12.14. The two
research wheels are pinned by version and PyPI SHA-256 in requirements.lock. Use a
new venv, binary wheels only and pip check. No arbitrary repository code is executed.

| Component | Source and license | Use |
|---|---|---|
| [CPython 3.12.14](https://www.python.org/) | PSF license | stdlib CSV, tests, hashes, archive reading |
| [NumPy 2.3.5](https://pypi.org/project/numpy/2.3.5/) | [upstream](https://github.com/numpy/numpy), BSD-3-Clause with bundled library notices | array operations and seeded bootstrap |
| [PyArrow 26.0.1](https://pypi.org/project/pyarrow/26.0.1/) | [Apache Arrow](https://github.com/apache/arrow), Apache-2.0 | bounded batch reads of three Parquet fields |
| [curl 8.14.1](https://curl.se/docs/copyright.html) | curl license | HTTPS transfers, no external scripts |
| [Git 2.56.1](https://git-scm.com/) | GPL-2.0 | versioned protocols and changes |
| [MT5 and Standard Library](https://www.mql5.com/en/docs/standardlibrary) | MetaQuotes proprietary distribution | required separately for EA compilation, no build tested or bundled |

Checked official PyPI release metadata, project links, wheel compatibility, package
licenses, repository activity, archive flags and declared runtime requirements.
Both numerical distributions reported no required additional Python packages and
no release vulnerabilities in the queried PyPI metadata. Both upstream projects
were active and unarchived. These are maintenance and packaging signals. There
was no exhaustive source audit or independent security certification. Native
parsers and bundled libraries remain a risk. Accept only hashed inputs, isolate
the environment and recheck advisories before reuse. Pip check passed. No package
requires or receives any trading account data.

## Alternatives considered

- [Optuna](https://github.com/optuna/optuna) MIT and [scikit-learn](https://github.com/scikit-learn/scikit-learn) BSD-3-Clause were active. Adding a hyperparameter search or trained classifier would expand selection bias without a validated target.
- [Backtrader](https://github.com/mementum/backtrader) GPL-3.0 had older upstream activity. [VectorBT](https://github.com/polakowo/vectorbt) had nonstandard license metadata. Neither was adopted. Direct simulation exposes ordering of protective levels and account halts for small fixed candidate sets.
- Pandas and SciPy are unnecessary for the current NumPy and standard-library calculations. No runtime AI dependency, pretrained model, third-party EA, broker API or external DLL is included.

Platform references include [CopyRates](https://www.mql5.com/en/docs/series/copyrates),
[OrderCalcProfit](https://www.mql5.com/en/docs/trading/ordercalcprofit),
[OrderCalcMargin](https://www.mql5.com/en/docs/trading/ordercalcmargin),
[symbol properties](https://www.mql5.com/en/docs/constants/environment_state/marketinfoconstants)
and [strategy testing](https://www.mql5.com/en/docs/runtime/testing).

## Integrated test build

The additional development dependency is the installed Debian x86-64
[GCC / G++ 14.2.0-19](https://gcc.gnu.org/gcc-14/) with standard C++17 library,
AddressSanitizer and UndefinedBehaviorSanitizer. See [GCC licensing and runtime
exception](https://gcc.gnu.org/onlinedocs/libstdc++/manual/license.html).
The compiler and its runtime are operating system prerequisites. They are not
redistributed. Local checks compiled with -Wall -Wextra -Werror, no FP contraction,
and the fault suite enabled both sanitizers. This is a host compatibility test.
The exact approved wheels, their bundled licenses and their hashes are used
unchanged by the offline package. No additional GitHub package was justified.

Reviewed official [transaction ordering](https://www.mql5.com/en/docs/event_handlers/ontradetransaction),
[Buy](https://www.mql5.com/en/docs/standardlibrary/tradeclasses/ctrade/ctradebuy),
[PositionModify](https://www.mql5.com/en/docs/standardlibrary/tradeclasses/ctrade/ctradepositionmodify)
and [PositionClose](https://www.mql5.com/en/docs/standardlibrary/tradeclasses/ctrade/ctradepositionclose).
In particular, a successful method return alone does not confirm execution.
Some other reference pages returned HTTP 403, including partial close, ticket
selection, fill-policy selection and file opening. Inspect the installed Trade.mqh
and confirm signatures and behavior in MetaEditor. No external MQL library was copied.
