# Contributing to giscoR

This guide explains how to propose a change to **giscoR**. Review the
[development contributing guide](https://rstd.io/tidy-contrib) and [code
review principles](https://code-review.tidyverse.org/) before submitting
a substantial contribution.

## Fixing typos

You can fix typos, spelling mistakes or grammatical errors in the
documentation directly in the **GitHub** web interface, as long as you
make the changes in the *source* file. This generally means editing
[**roxygen2**
comments](https://roxygen2.r-lib.org/articles/roxygen2.html) in an `.R`
file, not an `.Rd` file. You can find the `.R` file that generates the
`.Rd` file by reading the “Please edit documentation in” comment on the
second line.

## Bigger changes

If you want to make a bigger change, first file an issue and make sure
someone from the team agrees that it is needed. If you have found a bug,
file an issue that illustrates it with a minimal
[**reprex**](https://www.tidyverse.org/help/#reprex). This will also
help you write a unit test, if needed. See the **tidyverse** guide on
[how to create a great issue](https://code-review.tidyverse.org/issues/)
for more advice.

### Pull request process

- Fork the package and clone it onto your computer. If you have not done
  this before, use
  `usethis::create_from_github("rOpenGov/giscoR", fork = TRUE)`.
- Install all development dependencies with
  [`pak::local_install_dev_deps()`](https://pak.r-lib.org/reference/local_install_dev_deps.html),
  then make sure the package passes `R CMD check` by running
  [`devtools::check()`](https://devtools.r-lib.org/reference/check.html).
  If `R CMD check` does not pass cleanly, ask for help before
  continuing.
- Create a **Git** branch for your pull request (PR). Use
  `usethis::pr_init("brief-description-of-change")`.
- Make your changes, commit them to **Git**, then create a PR by running
  [`usethis::pr_push()`](https://usethis.r-lib.org/reference/pull-requests.html)
  and following the prompts in your browser. The PR title should briefly
  describe the change. The PR body should contain `Fixes #issue-number`
  when the PR closes an issue.
- For user-facing changes, add a bullet to the development section of
  `NEWS.md`. Put bullets that do not mention a function first, then
  order the rest alphabetically by function name. Follow the style at
  <https://style.tidyverse.org/news.html>.

### Code style

- New code should follow the [**tidyverse** style
  guide](https://style.tidyverse.org). You can use
  [**Air**](https://posit-dev.github.io/air/) to apply this style, but
  do not restyle code unrelated to your PR.
- We use [**roxygen2**](https://cran.r-project.org/package=roxygen2)
  with [**Markdown**
  syntax](https://roxygen2.r-lib.org/articles/rd-formatting.html) for
  documentation.
- We use [**testthat**](https://cran.r-project.org/package=testthat) for
  unit tests. Contributions that include test cases are easier to
  accept.

## Code of conduct

Please note that the **giscoR** project is released with a [Contributor
Code of
Conduct](https://ropengov.github.io/giscoR/dev/CODE_OF_CONDUCT.md). By
contributing to this project you agree to abide by its terms.
