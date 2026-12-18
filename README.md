# bats-mock

Mocking/stubbing library for [BATS (Bash Automated Testing System)][bats-core]

This is a fork of [jasonkarns/bats-mock][upstream].
Thank you to [Jason Karns][jasonkarns]
for extracting, publishing and maintaining the original.

The original stays close to the stubs in [ruby-build][].
This fork does not aim to: the intent is to add more features and fixes.

### Changes from the original

- Quoted patterns, such as `-c 'two words'`.
- `unstub` says which calls were missing, mismatched or extra,
  and no longer runs the commands of unused plan lines.
- `stub_repeated` fails on a call that matches no plan line,
  and no longer affects later stubs of the same program.
- Each test gets its own mock directory.
- A pattern matches as a glob or literally, so `[0]` matches `[0]`.
- Program names containing dots can be stubbed,
  as can tools the library uses itself, such as `rm` and `cat`.

## Installation

### Git

The recommended installation is with git-subtree.
Assuming your project's bats tests are in `test/`:

```console
git subtree add --prefix test/helpers/bats-mock https://github.com/thespags/bats-mock main --squash

# pull later changes with:
# git subtree pull --prefix test/helpers/bats-mock https://github.com/thespags/bats-mock main --squash
```

then in `test/test_helper.bash`:

```bats
load helpers/bats-mock/stub
```

If the repository is in a directory named `bats-mock` on `BATS_LIB_PATH`,
this works too:

```bats
bats_load_library bats-mock
```

The [npm package named `bats-mock`](https://www.npmjs.com/package/bats-mock)
is the original, not this fork.

## Usage

After loading `bats-mock/stub` you have two new functions defined:

- `stub`: for creating new stubs,
  along with a plan with expected args and the results to return when called.
- `unstub`: for cleaning up, and also verifying that the plan was fullfilled.

### Stubbing

The `stub` function takes a program name as its first argument;
any remaining arguments go into the stub plan.

Each plan line represents an expected invocation:
a list of expected arguments followed by the command to execute,
separated with a colon.

```text
arg1 arg2 ... : only_run if args matched
```

The expected args (and the colon) is optional.

Each expected argument is a glob pattern (`*`, `?`, `[...]`),
and also matches an argument identical to it.
Arguments beyond the patterns are ignored.

Quote a pattern to keep spaces in one argument,
or to match glob characters literally:

```bats
stub ssh "host 'uptime -p' : echo up"
stub find "-name '*.txt' : echo notes.txt"
```

Quotes work as in the shell, but nothing is expanded or evaluated.
If the quoted reading does not match,
the pattern is also tried split on spaces with the quotes kept,
so `'{"id":1}'` still matches that JSON.

To turn quoting off and treat quotes as ordinary characters,
as the original does, set this before or after loading the library:

```bats
BATS_MOCK_QUOTED_PATTERNS=0
```

So, in order to stub `date`,
we could use something like this in a test case
(where `format_date` is the function under test,
relying on data from the `date` command):

```bats
load helper

# this is the "code under test"
# it would normally be in another file
format_date() {
  date -r 222
}

setup() {
  _DATE_ARGS='-r 222'
  stub date \
      "${_DATE_ARGS} : echo 'I am stubbed!'" \
      "${_DATE_ARGS} : echo 'Wed Dec 31 18:03:42 CST 1969'"
}

teardown() {
  unstub date
}

@test "date format util formats date with expected arguments" {
  result="$(format_date)"
  [ "$result" == 'I am stubbed!' ]

  result="$(format_date)"
  [ "$result" == 'Wed Dec 31 18:03:42 CST 1969' ]
}
```

This verifies that `format_date` indeed called `date`
using the args defined in `${_DATE_ARGS}`
(which can not be declared in the test-case with local),
and made proper use of the output of it.

The plan is verified, one by one, as the calls come in.
Finally, when the stub is removed with `unstub`,
there is a final check to ensure there are no remaining un-met plans
(which would indicated an expected invocation that did not occur).

A failing `unstub` explains itself,
even if the code under test hid the failed call:

```text
ssh: invocation 1 did not match
  expected: host 'uptime -p'
  got:      host uptime
```

### Using functions

The command in a plan line can call a function.
It runs in a separate Bash process, so export the function first:

```bats
fake_date() { echo "faked with $*"; }
export -f fake_date

stub date '-r 222 : fake_date "$@"'
```

Use single quotes around the plan line,
so that `"$@"` means the arguments of the stubbed call.

### Repeated stubs

`stub_repeated` takes the same plan as `stub`,
but every call runs the first line that matches, in any order.
`unstub` still requires at least as many calls as there are plan lines.

### Unstubbing

Once the test case is done,
you should call `unstub <program>` in order to clean up the temporary files,
and make a final check that all the plans have been met for the stub.

## How it works

Under the covers, `bats-mock` uses three scripts to manage the stubbed programs/functions.

First, it is the command (or program) itself,
which when the stub is created is placed in
(or rather, the `binstub` script is sym-linked to)
`${BATS_MOCK_BINDIR}/${program}`
(which is added to your `PATH` when loading the stub library).
Secondly, it creates a stub plan,
based on the arguments passed when creating the stub.
And finally, during execution, the command invocations are
tracked in a stub run file which is checked once the command is `unstub`'ed.
The `${program}-stub-[plan|run]` files are both in `${BATS_MOCK_TMPDIR}`.

### Caveat

If you stub functions, make sure to unset them,
or the stub script won't be called,
as the function will shadow the binstub script on the `PATH`.

## Credits

Extracted from the [ruby-build][] test suite.
Many thanks to its author and contributors:
[Sam Stephenson][sstephenson] and [Mislav Marohnić][mislav].

[ruby-build]: https://github.com/sstephenson/ruby-build
[upstream]: https://github.com/jasonkarns/bats-mock
[jasonkarns]: https://github.com/jasonkarns
[sstephenson]: https://github.com/sstephenson
[mislav]: https://github.com/mislav
[bats-core]: https://github.com/bats-core
