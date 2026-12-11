inifile [![Build Status](https://secure.travis-ci.org/TwP/inifile.png)](http://travis-ci.org/TwP/inifile)
=======

This is a native Ruby package for reading and writing INI files.


Description
-----------

Although made popular by Windows, INI files can be used on any system thanks
to their flexibility. They allow a program to store configuration data, which
can then be easily parsed and changed. Two notable systems that use the INI
format are Samba and Trac.

More information about INI files can be found on the [Wikipedia Page](http://en.wikipedia.org/wiki/INI_file).

### Properties

The basic element contained in an INI file is the property. Every property has
a name and a value, delimited by an equals sign *=*. The name appears to the
left of the equals sign and the value to the right.

    name=value

### Sections

Section declarations start with *[* and end with *]* as in `[section1]` and
`[section2]` shown in the example below. The section declaration marks the
beginning of a section. All properties after the section declaration will be
associated with that section.

### Comments

All lines beginning with a semicolon *;* or a number sign *#* are considered
to be comments. Comment lines are ignored when parsing INI files.

### Example File Format

A typical INI file might look like this:

    [section1]
    ; some comment on section1
    var1 = foo
    var2 = doodle
    var3 = multiline values \
    are also possible

    [section2]
    # another comment
    var1 = baz
    var2 = shoodle


Implementation
--------------

The format of INI files is not well defined. Several assumptions are made by
the **inifile** gem when parsing INI files. Most of these assumptions can be
modified at, but the defaults are listed below.

### Global Properties

If the INI file lacks any section declarations, or if there are properties
decalared before the first section, then these properties will be placed into
a default "global" section. The name of this section can be configured when
creating an `IniFile` instance.

### Duplicate Properties

Duplicate properties are allowed in a single section. The last property value
set is the one that will be stored in the `IniFile` instance.

    [section1]
    var1 = foo
    var2 = bar
    var1 = poodle

The resulting value of `var1` will be `poodle`.

### Duplicate Sections

If you have more than one section with the same name then the sections will be
merged. Duplicate properties between the two sections will follow the rules
discussed above. Properties in the latter section will override properties in
the earlier section.

### Comments

The comment character can be either a semicolon *;* or a number sign *#*. The
comment character can appear anywhere on a line including at the end of a
name/value pair declaration. If you wish to use a comment character in your
value then you will need to either escape the character or put the value in
double quotations.

    [section1]
    var1 = foo  # a comment
    var2 = "foo # this is not a comment"
    var3 = foo \# this is not a comment either

### Multi-Line Values

Values can be continued onto multiple lines in two separate ways. Putting a
slash at the end of a line will continue the value declaration to the next
line. When parsing, the trailing slash will be consumed and **will not**
appear in the resulting value. Comments can appear to the right of the
trailing slash.

    var1 = this is a \  # these comments will
    multiline value     # be ignored by the parser

In the above example the resulting value for `var1` will be `this is a
multiline value`. If you want to preserve newline characters in the value then
quotations should be used.

    var2 = "this is a
    multiline value"

The resulting value for `var2` will be `this is a\nmultiline value`.

### Escape Characters

Several escape characters are supported within the **value** for a property.
These escape sequences will be applied to quoted and unquoted values alike.
You can enable or disable escaping by setting the **escape** flag to true or
false when creating an IniFile instance.

* \0 -- null character
* \n -- newline character
* \r -- carriage return character
* \t -- tab character
* \\\\ -- backslash character

The backslash escape sequence is only needed if you want one of the escape
sequences to appear literally in your value. For example:

    property = this is not a tab \\t character

### Value Type Casting

Some values will be type cast when parsed by the code. Those values are
booleans, integers, floats, and empty strings are cast to `nil`.

* ""  -->  nil
* "42"  -->  42
* "3.14159"  -->  3.14159
* "true"  -->  true
* "false"  -->  false
* "normal string"  -->  "normal string"

Pretty basic stuff.

Values that come from an environment variable (see
[Environment Variables](#environment-variables)) are never type cast. A value
that is only a `${SECTION:NAME}` or `${NAME}` reference (see
[Referring to Earlier Values](#referring-to-earlier-values)) keeps the type of
the variable it refers to.

### Environment Variables

A value can be taken from an environment variable. This keeps secrets such as
passwords out of the INI file. Write `ENV['NAME']` or `ENV["NAME"]` where the
value belongs, and the content of the environment variable `NAME` is used when
the INI text is parsed. A reference can be the whole value or just a part of
it.

Here is a file called `db.ini`:

    [env]
    org_home = ENV['ORG_HOME']

    [app]
    app = sample

    [db]
    username = ENV['DB_POSTGRES_USER']
    password = ENV['DB_POSTGRES_PASSWORD']
    server   = ENV['DB_POSTGRES_SERVER']
    port     = ENV['DB_POSTGRES_PORT']
    log_dir  = ENV['ORG_HOME']/logs

Set the variables in your shell (tcsh) and load the file:

    % setenv ORG_HOME /efs
    % setenv DB_POSTGRES_USER dbuser
    % setenv DB_POSTGRES_PASSWORD secret
    % setenv DB_POSTGRES_SERVER db.example.com
    % setenv DB_POSTGRES_PORT 5432

Then read the file from Ruby:

    ini = IniFile.load('db.ini')
    ini['db']['username']   #=> "dbuser"
    ini['db']['server']     #=> "db.example.com"
    ini['db']['port']       #=> "5432"
    ini['db']['log_dir']    #=> "/efs/logs"

#### Missing variables

A reference to a variable that is not set raises an `IniFile::Error` that names
the variable and shows the line:

    IniFile.load('db.ini')
    #=> IniFile::Error: Environment variable DB_POSTGRES_USER is not set: "username = ENV['DB_POSTGRES_USER']"

A variable that is set but empty gives an empty String.

#### Types

A value taken from the environment is always a String and is used exactly as
it is. It is not type cast, so `5432` stays the String `"5432"` and `0123` and
`true` keep their text. It is not unescaped, it is not scanned for comment
characters, and it is not scanned for further references. Convert it yourself
when you need another type:

    ini['db']['port'].to_i   #=> 5432

A value that mixes plain text and a reference is also a String. The plain text
around the reference is unescaped like any other value, so `\t` is a tab.

#### What counts as a reference

* `NAME` must be a valid variable name: letters, digits and underscores, not
  starting with a digit. Text such as `ENV[NAME]`, `ENV['1ABC']` or
  `MYENV['NAME']` is left alone.
* Putting the whole value in double quotes turns the reference off, so
  `"ENV['NAME']"` is the literal text `ENV['NAME']`.
* References are only looked for when INI text is parsed. Values you assign
  yourself, or pass in a Hash with `:content`, are never expanded.

#### Turning it off

Expansion is on by default. Pass `:env => false` to `IniFile.load` or
`IniFile.new` to read the text as it is:

    ini = IniFile.load('db.ini', :env => false)
    ini['db']['username']   #=> "ENV['DB_POSTGRES_USER']"

Do this for INI content you do not trust, because otherwise the content can
read any environment variable.

#### Writing the file back

`write` and `save` keep the references by default, so a secret taken from the
environment does not end up in the file. A value that was read from a
reference and has not been changed since is written back as its original text.
This covers the `${SECTION:NAME}` and `${NAME}` references of the next section
too:

    ini.write                         # password = ENV['DB_POSTGRES_PASSWORD']

The references survive `dup`, `clone` and `merge`: when an IniFile is merged
in, its references are carried over. A value you changed is written as it is.
The same goes for the values of a section you replace with
`ini['db'] = { ... }`, a section you delete and create again, and a plain Hash
you merge in.

Pass `:expand_env => true` to write the real values instead. This replaces
`${SECTION:NAME}` and `${NAME}` references as well:

    ini.write(:filename => 'copy.ini', :expand_env => true)
                                      # password = secret

`to_s` always shows the expanded values:

    puts ini.to_s                     # password = secret

### Referring to Earlier Values

A value can refer to a variable that was set earlier in the same INI file. This
keeps text that is used in several places in one spot. There are two forms:

* `${SECTION:NAME}` refers to the variable `NAME` in the section `SECTION`.
* `${NAME}` refers to the variable `NAME` in the section the line is in, so the
  section name can be left out.

Here is a file called `paths.ini`:

    [env]
    org_run = /efs/run

    [app]
    app = sample

    [paths]
    base          = ${env:org_run}/${app:app}
    data          = ${base}/data
    result        = ${base}/res
    prefix_result = res

Reading it gives:

    ini = IniFile.load('paths.ini')
    ini['paths']['base']     #=> "/efs/run/sample"
    ini['paths']['data']     #=> "/efs/run/sample/data"
    ini['paths']['result']   #=> "/efs/run/sample/res"

#### Rules

* The variable must have been set earlier in the file. With `${SECTION:NAME}`
  it can be in any section, including the current one. With `${NAME}` it must
  be in the current section. A reference to a variable that is not set yet, or
  not at all, raises an `IniFile::Error` that names the reference:

      IniFile::Error: Variable ${nope} has not been set earlier in the file: "x = ${nope}"

  A `${NAME}` that is meant for another section needs the section name. The
  same name in a different section is a different variable, so `${base}` in
  `[other]` does not see `base` from `[paths]`.

* A value that is only a reference gets the referenced value with its type, so
  `port = ${db:port}` is an Integer when `db:port` is one. When a reference is
  mixed with other text the values are inserted as text and the result is a
  String. An empty value (`nil`) becomes empty text.
* It works together with `ENV['NAME']` references in one value, for example
  `bin = ENV['ORG_HOME']/${app:app}/bin`. The text that is inserted for a
  reference is used as it is and is not scanned for further references.
* `SECTION` and `NAME` must match exactly, including case and spaces. Neither
  can be empty and neither can contain a colon or a closing brace. Text such
  as `${}`, `${:name}`, `${section:}`, `${a:b:c}`, an unclosed `${name` or
  `$section:name` is left alone.
* Every other `${...}` is a reference, including `${HOME}`. That is not an
  environment variable: use `ENV['HOME']` for that. Shell text such as
  `${HOME}` or `${NAME:-default}` in a value raises an error, so quote the
  value or turn interpolation off (see below) if you need it as plain text.
* Putting the whole value in double quotes turns the references off, so
  `"${app:app}"` is the literal text `${app:app}`.
* References are only looked for when INI text is parsed, like `ENV['NAME']`.

#### Turning it off

References are replaced by default. Pass `:interpolate => false` to
`IniFile.load` or `IniFile.new` to read the text as it is. Do this, or quote the
value, if a value contains text that only looks like a reference, such as the
shell text `${HOME}`:

    ini = IniFile.load('paths.ini', :interpolate => false)
    ini['paths']['base']   #=> "${env:org_run}/${app:app}"
    ini['paths']['data']   #=> "${base}/data"

#### Writing back

A value with `${SECTION:NAME}` or `${NAME}` references is written back with its
original text, as described for `ENV['NAME']` above. This also keeps a secret
hidden when it reaches a value through a reference. If `db:password` comes from
the environment, then `url = pg://${db:user}:${db:password}@host` is written
with the references and not with the password.

The references are written as they were read, so the variables they refer to
must still be set earlier in the file when it is read again. For `${NAME}` that
means earlier in the same section. That holds for a file that is read and
written back. Keep it in mind if you reorder sections or properties, or add
references yourself. `:expand_env => true` writes the values instead.

Install
-------

    gem install inifile

That installs the released gem. The environment variable and `${...}` features
described above are in version 3.1.0 and later, so to get them from a checkout
of this repository build and install the gem yourself:

    mkdir -p pkg
    gem build inifile.gemspec -o pkg/inifile.gem
    gem install pkg/inifile.gem


Testing
-------

To run the tests:

    $ rake

or, without rake:

    $ ruby test/test_inifile.rb


Examples
--------

    require 'inifile'
    myini = IniFile.load('mytest.ini')
    myini.each_section do |section|
      puts "I want #{myini[section]['somevar']} printed here!"
    end

Reading a password from the environment instead of keeping it in the file (see
[Environment Variables](#environment-variables)):

    # db.ini contains:  password = ENV['DB_POSTGRES_PASSWORD']
    myini = IniFile.load('db.ini')
    myini['db']['password']   #=> the content of DB_POSTGRES_PASSWORD
    myini.save                # db.ini still contains the ENV['...'] reference

Reusing a value inside a file with `${NAME}` and `${SECTION:NAME}` (see
[Referring to Earlier Values](#referring-to-earlier-values)):

    # paths.ini contains:
    #   [paths]
    #   base = /efs/run
    #   data = ${base}/data
    myini = IniFile.load('paths.ini')
    myini['paths']['data']    #=> "/efs/run/data"
    myini.save                # paths.ini still contains ${base}/data

Contributing
------------

Contributions are gladly welcome! For small modifications (fixing typos,
improving documentation) you can use GitHub's in-browser editing capabilities
to create a pull request. For larger modifications I would recommend forking
the project, creating your patch, and then submitting a pull request.

Mr Bones is used to manage rake tasks and to install dependent files. To setup
your environment ...

    $ gem install bones
    $ rake gem:install_dependencies

And always remember that `rake -T` will show you the list of available tasks.


License
-------

MIT License
Copyright (c) 2006 - 2014

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
'Software'), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED 'AS IS', WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
