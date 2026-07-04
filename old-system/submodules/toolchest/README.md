= The Toolchest of Useful Programs, Scripts, and other Command-line Oddities

== Introduction

This repository is a collection of useful tools I've accumulated over the
years. It contains highly-personalized code I use---or have used---on a regular
basis in the course of my work. Rather than allow such useful programs to be
scattered to the four winds, and often, reimplemented again and again, I have
instead chosen to accumulate them here. 

The basic idea is similar in spirit to how carpenters of old used to build and
use toolchests, each highly customized, to hold their tools. Often, such chests
were themselves works of art, intended to showcase the craft and skill of their
owners. A prime example of this craft is the famous Seaton toolchest, made by
Benjamin Seaton around 1796. This chest not only contained all of his tools,
but also organized them neatly, and was itself a beautiful work of art.

![Seaton Toolchest (interior view)](Seaton_Tool_Chest.jpg "Seaton Toolchest")

In _this_ toolchest, I have chosen to follow the Filesystem Hierarchy Standard,
herein enshrined under the directory `local`. Any code I have to compile to use
is organized either in `local/share/subproject`, or `local/src/file...`. For
programs with no build system and only a single file or two, I prefer the
`local/src` location. For anything more complex, especially anything that is
placed into a git submodule, I place that submodule under
`local/share/project-name`

== The requirement of help

Any program I produce, whether it be a script or compiled code, that offers a
commandline interface, _must_ respond to `--help` and render help text. To make
this as simple as I can, I've designed two small scripts `renderhelp` and
`weave`. `renderhelp` is a program that consumes another file, along with a
single argument specifying a "special comment character" and an argument
specifying how _line_ comments are denoted. By default, the special comment
character is `.`, and the comment character is `#`, which works for most
scripts. The program strips out contiguous blocks denoted by special comments,
then strips the comment characters and passes the text to `rich` to render as
markdown. This allows me to have highlighting and basic markup right on the
terminal, when the `--help` option is supplied. 

This also means that scripts can offer help simply by adding the following line
right after the "shebang":

```bash
test "$1" = '--help' && renderhelp  input $0 set && exit 1
```

Then, you simply write your help text as a set of comment blocks with special
comment characters to introduce them:

```bash
#. = programname

#. == SYNOPSIS

#. your synopsis

#. == DESCRIPTION

#. your description

#. == OPTIONS

#. option-name    option description
```

See `renderHelp --help` for details.

== Options

I handle options and command lines quite differently from the normal approach.
Traditionally, UNIX tools take "short" or "long" options, specified by strings
like "-s" or "--option" respectively. There's a few major shortcomings with
this approach however. First, the options specify _keys_, and their values, but
there's no organizational principle around the options themselves. For
instance, you may want to set an option by reading from a file, an environment
variable, or asking the user. If you want to offer the user the choice of these
approaches, you can only really do so by using several options in a group, like
`--set-option-from-environment`, `--set-option-from-file`, and
`--set-option-from-prompt` or something like that. The second problem is the
fact that there are potentially many differnt actions you may want to take with
an option or its value, but the standard approach only offers one choice: set
it and overwrite previous settings.

My approach is inspired by Reverse Polish Notation (RPN) languages, such as
FORTH, where you specify the operands first, then an operator, which eagerly
evaluates and pushes its result back onto the same stack the operands were
pushed to. This allows me to provide several different _actions_ a user can
choose from to handle a particular keyword or keyword-value pair. This also
provides us with a very handy configuration language one can use either from
within an environment variable, or a set of configuration files. All of this
utility is provided by the `parseCommand` program, which prints out text that
can be `eval`ed by bash directly. So, processing command lines (and
configuration files, environments, &c.) is as simple as `eval $(processCommand
$@)`, which then sets the declarative array `options` for you. Now, just
interrogate that array for anything you need. See `parseCommand --help` for
details.
