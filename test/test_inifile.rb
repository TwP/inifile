# encoding: UTF-8

libpath = File.expand_path '../../lib', __FILE__
require File.join(libpath, 'inifile')
require 'fileutils'
require 'test/unit'


class TestIniFile < Test::Unit::TestCase

  def setup
    @ini_file = IniFile.new(:filename => 'test/data/good.ini')
    @contents = [
      ['section_one', 'one', 1],
      ['section_one', 'two', 2],
      ['section_two', 'three', -3],
      ['section_two', 'multi', "multiline support"],
      ['section three', 'four', true],
      ['section three', 'five', false],
      ['section three', 'six', 6.0],
      ['section_five', 'seven and eight', '7 & 8']
    ].sort

    FileUtils.rm_rf "test/data/tmp.ini"
    FileUtils.cp    "test/data/good.ini", "test/data/tmp.ini"
  end

  def teardown
    FileUtils.rm_rf "test/data/tmp.ini"
  end

  def test_class_load
    ini_file = IniFile.load 'test/data/good.ini'
    assert_instance_of IniFile, ini_file

    # see if we can parse different style comments
    assert_raise(IniFile::Error) {IniFile.load 'test/data/comment.ini', :comment => ';'}

    ini_file = IniFile.load 'test/data/comment.ini', :comment => '#'
    assert_instance_of IniFile, ini_file

    # see if we can parse mixed style comments
    assert_raise(IniFile::Error) {IniFile.load 'test/data/mixed_comment.ini', :comment => '#'}

    ini_file = IniFile.load 'test/data/mixed_comment.ini', :comment => ';#'
    assert_instance_of IniFile, ini_file

    # see if we can parse different style param separators
    assert_raise(IniFile::Error) {IniFile.load 'test/data/param.ini'}

    ini_file = IniFile.load 'test/data/param.ini', :parameter => ':'
    assert_instance_of IniFile, ini_file

    # make sure we error out on files with bad lines
    assert_raise(IniFile::Error) {IniFile.load 'test/data/bad_1.ini'}
  end

  def test_clone
    clone = @ini_file.clone
    assert_equal @ini_file, clone
    assert !clone.frozen?

    # the clone should be completely independent of the original
    clone['new_section']['one'] = 1
    assert_not_equal @ini_file, clone

    # the frozen state is also copied to clones
    @ini_file.freeze
    assert @ini_file.frozen?

    clone = @ini_file.clone
    assert clone.frozen?
  end

  def test_delete_section
    assert_nil @ini_file.delete_section('section_nil')

    h = {'one' => 1, 'two' => 2}
    assert_equal true, @ini_file.has_section?('section_one')
    assert_equal h, @ini_file.delete_section('section_one')
    assert_equal false, @ini_file.has_section?('section_one')
    assert_nil @ini_file.delete_section('section_one')
  end

  def test_dup
    dup = @ini_file.dup
    assert_equal @ini_file, dup
    assert !dup.frozen?

    # the duplicate should be completely independent of the original
    dup['new_section']['one'] = 1
    assert_not_equal @ini_file, dup

    # the frozen state, however, is not copied
    @ini_file.freeze
    assert @ini_file.frozen?

    dup = @ini_file.dup
    assert !dup.frozen?
  end

  def test_each
    ary = []
    @ini_file.each {|*args| ary << args}

    assert_equal @contents, ary.sort

    ary = []
    IniFile.new(:filename => 'temp.ini').each {|*args| ary << args}
    assert_equal [], ary
  end

  def test_each_section
    expected = [
      'section_one', 'section_two', 'section three',
      'section_four', 'section_five'
    ].sort

    ary = []
    @ini_file.each_section {|section| ary << section}

    assert_equal expected, ary.sort

    ary = []
    IniFile.new(:filename => 'temp.ini').each_section {|section| ary << section}
    assert_equal [], ary
  end

  def test_eql_eh
    assert @ini_file.eql?(@ini_file)
    assert @ini_file.eql?(@ini_file.clone)
    assert !@ini_file.eql?('string')
    assert !@ini_file.eql?(IniFile.new(:content => ''))
  end

  def test_freeze
    assert_equal false, @ini_file.frozen?
    @ini_file.each_section do |s|
      assert_equal false, @ini_file[s].frozen?
    end

    @ini_file.freeze

    assert_equal true, @ini_file.frozen?
    @ini_file.each_section do |s|
      assert_equal true, @ini_file[s].frozen?
    end
  end

  def test_has_section_eh
    assert_equal true,  @ini_file.has_section?('section_one')
    assert_equal false, @ini_file.has_section?('section_ten')
    assert_equal true,  @ini_file.has_section?(:section_two)
    assert_equal false, @ini_file.has_section?(nil)

    ini_file = IniFile.new(:filename => 'temp.ini')
    assert_equal false, ini_file.has_section?('section_one')
    assert_equal false, ini_file.has_section?('one')
    assert_equal false, ini_file.has_section?('two')
  end

  def test_index
    expected = {
      'one' => 1,
      'two' => 2
    }
    assert_equal expected, @ini_file[:section_one]

    expected = {'three' => -3, 'multi' => "multiline support"}
    assert_equal expected, @ini_file['section_two']

    expected = {
      'four' => true,
      'five' => false,
      'six'  => 6.0,
    }
    assert_equal expected, @ini_file['section three']

    expected = {}
    assert_equal expected, @ini_file['section_four']

    expected = {'seven and eight' => '7 & 8'}
    assert_equal expected, @ini_file['section_five']

    expected = {}
    assert_equal expected, @ini_file['section_six']

    assert_nil @ini_file[nil]

    expected = {}
    ini_file = IniFile.new(:filename => 'temp.ini')
    assert_equal expected, ini_file['section_one']
    assert_equal expected, ini_file['one']
    assert_nil ini_file[nil]
  end

  def test_match
    expected = {
     "section_two" => {
        "three" => -3, "multi" => "multiline support"
      },
      "section three" => {
        "four" => true, "five"=> false, "six" => 6.0
      }
    }
    assert_equal expected, @ini_file.match(/(two|three)/)

    # the match function should not delete entries from the inifile hash
    assert_equal({'seven and eight' => '7 & 8'}, @ini_file['section_five'])

    expected = {}
    assert_equal expected, @ini_file.match(/houndreds/)
  end

  def test_initialize
    # see if we can parse different style comments
    #assert_raise(IniFile::Error) {IniFile.new 'test/data/comment.ini'}

    ini_file = IniFile.new(:filename => 'test/data/comment.ini', :comment => '#')
    assert ini_file.has_section?('section_one')
    assert_equal '20 + 22 = 42', ini_file['section_two']['multi']

    # see if we can parse different style param separators
    assert_raise(IniFile::Error) {IniFile.new(:filename => 'test/data/param.ini')}

    ini_file = IniFile.new(:filename => 'test/data/param.ini', :parameter => ':')
    assert ini_file.has_section?('section_one')
    assert_equal 1, ini_file['section_one']['one']
    assert_equal 2, ini_file['section_one']['two']

    # make sure we error out on files with bad lines
    assert_raise(IniFile::Error) {IniFile.new :filename => 'test/data/bad_1.ini'}
  end

  def test_initialize_from_string_without_ending_newline
    content = "[section_one]\n  foo=bar"
    ini_file = IniFile.new(:content => content)
    assert ini_file.has_section?('section_one')
    assert_equal 'bar', ini_file['section_one']['foo']
  end

  def test_initialize_from_string
    content = File.read('test/data/good.ini')

    ini_file = IniFile.new(:content => content, :comment => ';')
    assert ini_file.has_section?('section_one')
    assert ini_file.has_section?('section_two')
    assert ini_file.has_section?('section three')
    assert ini_file.has_section?('section_four')
    assert ini_file.has_section?('section_five')

    assert_equal '7 & 8', ini_file['section_five']['seven and eight']
  end

  def test_initialize_from_hash
    hash = {
      'section one' => {
        'foo' => 'bar',
        'baz' => 'buz'
      },
      'colors' => {
        'perrywinkle' => '7e6ff3',
        'steelblue' => '4682b4'
      },
      'empty' => nil
    }

    ini_file = IniFile.new(:content => hash)
    assert ini_file.has_section?('section one')
    assert ini_file.has_section?('colors')
    assert ini_file.has_section?('empty')

    assert_equal %w[baz foo], ini_file['section one'].keys.sort
    assert_equal 'bar', ini_file['section one']['foo']
    assert_equal 'buz', ini_file['section one']['baz']

    assert_equal %w[perrywinkle steelblue], ini_file['colors'].keys.sort
    assert_equal '7e6ff3', ini_file['colors']['perrywinkle']
    assert_equal '4682b4', ini_file['colors']['steelblue']

    assert_empty ini_file['empty']
  end

  def test_sections
    expected = [
      'section_one', 'section_two', 'section three',
      'section_four', 'section_five'
    ].sort

    assert_equal expected, @ini_file.sections.sort

    ini_file = IniFile.new(:filename => 'temp.ini')
    assert_equal [], ini_file.sections
  end

  def test_write
    tmp = 'test/data/temp.ini'
    File.delete tmp if Kernel.test(?f, tmp)

    @ini_file.save(:filename => tmp)
    assert_equal true, Kernel.test(?f, tmp)

    File.delete tmp if Kernel.test(?f, tmp)

    ini_file = IniFile.new(:filename => tmp)
    ini_file.save
    assert_nil Kernel.test(?s, tmp)

    File.delete tmp if Kernel.test(?f, tmp)
  end

  def test_read
    assert @ini_file.has_section?('section_one')

    @ini_file['section_one']['one'] = 42
    @ini_file['section_one']['two'] = 42
    assert_equal 42, @ini_file['section_one']['one']
    assert_equal 42, @ini_file['section_one']['two']

    @ini_file.read
    assert_equal 1, @ini_file['section_one']['one']
    assert_equal 2, @ini_file['section_one']['two']

    @ini_file.read(:filename => 'test/data/mixed_comment.ini')
    assert_equal false, @ini_file.has_section?('section_two')
  end

  def test_modifies_current_keys
    ini = IniFile.load("test/data/tmp.ini")
    ini["section one"]["one"] = 17
    ini.save

    assert File.read("test/data/tmp.ini") =~ /one = 17/
  end

  def test_can_add_key_to_inifile
    ini_file = IniFile.new(:filename => "test/data/tmp.ini")
    ini_file["new_section"] = {}
    ini_file.save

    assert File.read("test/data/tmp.ini") =~ /\[new_section\]/
  end

  def test_adds_correct_key_to_inifile
    ini_file = IniFile.new(:filename => "test/data/tmp.ini")
    ini_file["foo"] = {}
    ini_file.save

    assert File.read("test/data/tmp.ini") =~ /\[foo\]/
  end

  def test_assigns_values_to_inifile
    ini_file = IniFile.new(:filename => "test/data/tmp.ini")
    ini_file["foo"] = {
      :bar => "baz"
    }

    assert_equal ini_file["foo"], { :bar => "baz" }
  end

  def test_assigns_correct_values_to_inifile
    ini_file = IniFile.new(:filename => "test/data/tmp.ini")
    ini_file["foo"] = {
      :one => "two"
    }

    assert_equal ini_file["foo"], { :one => "two" }
  end

  def test_assignment_stringifies_key
    ini_file = IniFile.new(:filename => "test/data/tmp.ini")
    ini_file["foo"] = {:one => :two}
    ini_file[:foo] = {}
    assert_equal ini_file["foo"], {}
  end

  def test_multiline_parsing
    ini_file = IniFile.load('test/data/multiline.ini')

    multiline = ini_file['section_three']
    expected = {"three" => "hello multiline", "other" => "stuff"}
    assert_equal expected, multiline

    multiple = ini_file['section_four']
    expected = {"four" => "hello multiple multilines",
                "five" => "multiple lines\ninside of quotations\npreserve everything" }
    assert_equal expected, multiple

    multiple = ini_file['empty_lines']
    expected = {'empty' => nil, 'not_empty' => 'full'}
    assert_equal expected, multiple
  end

  def test_merge
    ini_file = @ini_file.merge(IniFile.load("test/data/merge.ini"))
    assert_equal 3, ini_file['section_one']['one']
    assert_equal 2, ini_file['section_one']['two']

    # make sure that the rest haven't changed
    assert_equal(-3, ini_file['section_two']['three'])

    # and that we got any additional sections too
    assert_equal 5, ini_file['section_five']['five']

    # original object is unchanged
    assert_equal 1, @ini_file['section_one']['one']
  end

  def test_merge_hash
    ini_file = @ini_file.merge({
      'section_one'  => { 'one'  => 3 },
      'section_five' => { 'five' => 5 }
    })
    assert_equal 3, ini_file['section_one']['one']
    assert_equal 2, ini_file['section_one']['two']

    # make sure that the rest haven't changed
    assert_equal(-3, ini_file['section_two']['three'])

    # and that we got any additional sections too
    assert_equal 5, ini_file['section_five']['five']

    # original object is unchanged
    assert_equal 1, @ini_file['section_one']['one']
  end

  def test_merge_invalid_hash
    bad_hash = { 'section_one' => [1, 2, 3, 4] }
    assert_raise(IniFile::Error) { @ini_file.merge(bad_hash) }

    bad_hash = { 'foo' => 'bar' }
    assert_raise(IniFile::Error) { @ini_file.merge(bad_hash) }

    not_a_hash = [['section_one', ['foo','bar'], ['baz', 'buz']]]
    assert_raise(IniFile::Error) { @ini_file.merge(not_a_hash) }

    ini_file = @ini_file.merge nil
    assert ini_file.eql?(@ini_file)
  end

  def test_parse_encoding
    ini_file = IniFile.new(:filename => "test/data/browscap.ini", :encoding => 'ISO-8859-1')
    assert_equal ini_file['www.substancia.com AutoHTTPAgent (ver *)']['Browser'], "Subst\xE2ncia".force_encoding('ISO-8859-1')
  end

  def test_write_encoding
    tmp = 'test/data/tmp.ini'
    File.delete tmp if Kernel.test(?f, tmp)

    @ini_file = IniFile.new(:filename => tmp, :encoding => 'UTF-8')
    @ini_file['testutf-8'] = {"utf-8" => "appr\u20accier"}

    @ini_file.save(:filename => tmp)

    test = File.open(tmp)
    assert_equal test.external_encoding.to_s, 'UTF-8'
  end

  def test_value_escaping
    ini_file = IniFile.load('test/data/escape.ini')
    escaped = ini_file['escaped']

    assert_equal %Q{There is a tab\tcharacter in here somewhere}, escaped['tabs']
    assert_equal %Q{Who uses these anyways?\r}, escaped['carriage return']
    assert_equal %Q{Trust newline!\nAlways there when you need him.\nSplittin' those lines.}, escaped['newline']
    assert_equal %Q{Who'd be silly enough to put\0 a null character in the middle of a string? Stroustrup would not approve!}, escaped['null']
    assert_equal %q{This string \t contains \n no \r special \0 characters!}, escaped['backslash']
    assert_equal %Q{Escaping works\tinside quoted strings!}, escaped['quoted']
  end

  # disabling escaping is no longer supported
  def test_value_escaping_disabled
    ini_file = IniFile.load('test/data/escape.ini', :escape => false)
    escaped = ini_file['escaped']

    assert_equal %Q{There is a tab\tcharacter in here somewhere}, escaped['tabs']
    assert_equal %Q{Who uses these anyways?\r}, escaped['carriage return']
    assert_equal %Q{Trust newline!\nAlways there when you need him.\nSplittin' those lines.}, escaped['newline']
    assert_equal %Q{Who'd be silly enough to put\0 a null character in the middle of a string? Stroustrup would not approve!}, escaped['null']
    assert_equal %q{This string \t contains \n no \r special \0 characters!}, escaped['backslash']
    assert_equal %Q{Escaping works\tinside quoted strings!}, escaped['quoted']
  end

  def test_global_section
    ini_file = IniFile.load('test/data/global.ini')

    assert_equal %w[global], ini_file.sections
    assert_equal 1, ini_file['global']['one']
    assert_equal 2, ini_file['global']['two']
  end

  def test_default_global_section
    ini_file = IniFile.load('test/data/global.ini', :default => 'nonce')

    assert_equal %w[nonce], ini_file.sections
    assert_equal 1, ini_file['nonce']['one']
    assert_equal 2, ini_file['nonce']['two']
  end

  def test_unescaped_section_header_as_value
    ini_file = IniFile.load('test/data/section.ini')

    assert_equal %w[section_one], ini_file.sections
    assert_equal '[value]', ini_file['section_one']['one']
    assert_equal 2, ini_file['section_one']['two']
  end

  def test_unmatched_quotes
    # missing a closing quote should raise an error
    assert_raise(IniFile::Error) { IniFile.load 'test/data/bad_2.ini' }
  end

  def test_continuation_at_end_of_file
    ini_file = IniFile.load('test/data/continuation.ini')

    assert_equal 1, ini_file['section_one']['one']
    assert_equal 2, ini_file['section_one']['two']

    assert_equal 'here is the last value', ini_file['section_two']['end-of-file']
  end

  def test_empty_comment_string
    ini_file = IniFile.load('test/data/merge.ini', :comment => nil)

    assert_equal 3, ini_file['section_one']['one']
    assert_equal 5, ini_file['section_five']['five']
  end

  # Run the block with the given environment variables set (a nil value
  # removes the variable). The previous environment is always restored.
  def with_env( vars )
    saved = {}
    vars.each_key { |name| saved[name] = ENV[name] }
    vars.each { |name, value| ENV[name] = value }
    yield
  ensure
    saved.each { |name, value| ENV[name] = value }
  end

  ENV_SAMPLE_VARS = {
    'ORG_TOP'              => 'top',
    'ORG_SUB'              => 'sub',
    'ORG_GRP'              => 'grp',
    'ORG_ROOT'             => '/org/root',
    'ORG_HOME'             => '/org/home',
    'DB_POSTGRES_USER'     => 'dbuser',
    'DB_POSTGRES_PASSWORD' => 's3cret',
    'DB_POSTGRES_SERVER'   => 'db.example.com',
    'DB_POSTGRES_PORT'     => '5432',
    'DB_POSTGRES_DATABASE' => 'efs_db',
    'DB_POSTGRES_SCHEMA'   => 'efs_schema'
  }.freeze

  # Yield test/data/env.ini loaded while its environment variables are set.
  def with_env_sample
    with_env(ENV_SAMPLE_VARS) { yield IniFile.load('test/data/env.ini') }
  end

  # Write the IniFile with the given method and options and return the text
  # that ended up in the file.
  def written_text( ini_file, method = :write, opts = {} )
    ini_file.public_send(method, opts.merge(:filename => 'test/data/tmp.ini'))
    File.read('test/data/tmp.ini')
  end

  def test_env_reference_sample_file
    with_env_sample do |ini_file|
      assert_equal %w[env app db], ini_file.sections

      assert_equal 'top',        ini_file['env']['org_top']
      assert_equal 'sub',        ini_file['env']['org_sub']
      assert_equal 'grp',        ini_file['env']['org_grp']
      assert_equal '/org/root',  ini_file['env']['org_root']
      assert_equal '/org/home',  ini_file['env']['org_home']

      assert_equal 'sample',     ini_file['app']['app']

      assert_equal 'dbuser',         ini_file['db']['username']
      assert_equal 's3cret',         ini_file['db']['password']
      assert_equal 'db.example.com', ini_file['db']['server']
      assert_equal 'efs_db',         ini_file['db']['database']
      assert_equal 'efs_schema',     ini_file['db']['schema']

      # values from the environment are not typecast, so the port is a String
      assert_equal '5432',           ini_file['db']['port']
    end
  end

  def test_env_reference_embedded_in_value
    content = <<-INI
[paths]
bin    = ENV['INIFILE_TEST_ROOT']/bin
both   = ENV['INIFILE_TEST_ROOT']:ENV["INIFILE_TEST_HOME"]
middle = prefix-ENV['INIFILE_TEST_ROOT']-suffix
    INI

    vars = {'INIFILE_TEST_ROOT' => '/opt/app', 'INIFILE_TEST_HOME' => '/home/x'}

    with_env(vars) do
      ini_file = IniFile.new(:content => content)

      assert_equal '/opt/app/bin',           ini_file['paths']['bin']
      assert_equal '/opt/app:/home/x',       ini_file['paths']['both']
      assert_equal 'prefix-/opt/app-suffix', ini_file['paths']['middle']
    end
  end

  def test_env_reference_to_unset_variable_raises
    with_env('INIFILE_TEST_UNSET' => nil) do
      error = assert_raise(IniFile::Error) {
        IniFile.new(:content => "[db]\npassword = ENV['INIFILE_TEST_UNSET']\n")
      }
      assert_match(/INIFILE_TEST_UNSET/, error.message)
    end
  end

  def test_embedded_env_reference_to_unset_variable_raises
    vars = {'INIFILE_TEST_ROOT' => '/opt/app', 'INIFILE_TEST_UNSET' => nil}

    with_env(vars) do
      error = assert_raise(IniFile::Error) {
        IniFile.new(:content => "[a]\npath = ENV['INIFILE_TEST_ROOT']/ENV['INIFILE_TEST_UNSET']\n")
      }
      assert_match(/INIFILE_TEST_UNSET/, error.message)
    end
  end

  def test_env_reference_to_empty_variable
    with_env('INIFILE_TEST_EMPTY' => '') do
      ini_file = IniFile.new(:content => "[a]\nvalue = ENV['INIFILE_TEST_EMPTY']\n")
      assert_equal '', ini_file['a']['value']
    end
  end

  def test_env_values_are_not_typecast
    vars = {
      'INIFILE_TEST_OCTAL' => '0123',
      'INIFILE_TEST_BOOL'  => 'true',
      'INIFILE_TEST_INT'   => '42',
      'INIFILE_TEST_FLOAT' => '3.14'
    }

    with_env(vars) do
      lines = vars.keys.map { |name| "#{name.downcase} = ENV['#{name}']" }
      ini_file = IniFile.new(:content => "[a]\n#{lines.join("\n")}\n")

      vars.each { |name, value| assert_equal value, ini_file['a'][name.downcase] }
    end
  end

  def test_env_values_are_inserted_verbatim
    # comment characters, a backslash-n sequence, quotes and edge spaces
    # must all survive exactly as they are in the environment
    secret = ' pa#ss;wo\\nrd "q" [x] '

    with_env('INIFILE_TEST_SECRET' => secret) do
      ini_file = IniFile.new(:content => "[a]\nvalue = ENV['INIFILE_TEST_SECRET']\n")
      assert_equal secret, ini_file['a']['value']
    end
  end

  def test_expanded_env_value_is_not_expanded_again
    vars = {'INIFILE_TEST_A' => "ENV['INIFILE_TEST_B']", 'INIFILE_TEST_B' => 'boom'}

    with_env(vars) do
      ini_file = IniFile.new(:content => "[a]\nvalue = ENV['INIFILE_TEST_A']\n")
      assert_equal "ENV['INIFILE_TEST_B']", ini_file['a']['value']
    end
  end

  def test_literal_text_around_env_reference_is_unescaped
    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      ini_file = IniFile.new(:content => "[a]\nvalue = ENV['INIFILE_TEST_ROOT']\\tend\n")
      assert_equal "/opt/app\tend", ini_file['a']['value']
    end
  end

  def test_quoted_env_reference_is_literal
    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      ini_file = IniFile.new(:content => %Q{[a]\nvalue = "ENV['INIFILE_TEST_ROOT']/bin"\n})
      assert_equal "ENV['INIFILE_TEST_ROOT']/bin", ini_file['a']['value']
    end
  end

  def test_env_lookalikes_are_literal
    content = <<-INI
[a]
glued   = MYENV['INIFILE_TEST_ROOT']
bare    = ENV[INIFILE_TEST_ROOT]
badname = ENV['1ABC']
lower   = env['INIFILE_TEST_ROOT']
    INI

    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      ini_file = IniFile.new(:content => content)

      assert_equal "MYENV['INIFILE_TEST_ROOT']", ini_file['a']['glued']
      assert_equal 'ENV[INIFILE_TEST_ROOT]',     ini_file['a']['bare']
      assert_equal "ENV['1ABC']",                ini_file['a']['badname']
      assert_equal "env['INIFILE_TEST_ROOT']",   ini_file['a']['lower']
    end
  end

  def test_env_reference_with_trailing_comment
    content = <<-INI
[a]
one = ENV['INIFILE_TEST_ROOT'] ; a comment
two = ENV['INIFILE_TEST_ROOT']/bin # another comment
    INI

    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      ini_file = IniFile.new(:content => content)

      assert_equal '/opt/app',     ini_file['a']['one']
      assert_equal '/opt/app/bin', ini_file['a']['two']
    end
  end

  def test_env_reference_in_continued_value
    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      ini_file = IniFile.new(:content => "[a]\nvalue = ENV['INIFILE_TEST_ROOT']\\\n/bin\n")
      assert_equal '/opt/app/bin', ini_file['a']['value']
    end
  end

  def test_env_expansion_can_be_disabled
    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      ini_file = IniFile.new(
        :content => "[a]\nvalue = ENV['INIFILE_TEST_ROOT']\nport = 5432\n",
        :env     => false
      )

      assert_equal "ENV['INIFILE_TEST_ROOT']", ini_file['a']['value']
      assert_equal 5432, ini_file['a']['port']
    end
  end

  def test_write_hides_env_references
    with_env_sample do |ini_file|
      written = written_text(ini_file)

      assert written.include?("org_top = ENV['ORG_TOP']\n"), written
      assert written.include?("password = ENV['DB_POSTGRES_PASSWORD']\n"), written
      assert written.include?("username = ENV['DB_POSTGRES_USER']\n"), written
      assert written.include?("port = ENV['DB_POSTGRES_PORT']\n"), written
      assert written.include?("database = ENV['DB_POSTGRES_DATABASE']\n"), written
      assert !written.include?('s3cret'), written

      # the file reads back to the same values
      assert_equal ini_file, IniFile.load('test/data/tmp.ini')
    end
  end

  def test_save_hides_env_references
    with_env_sample do |ini_file|
      written = written_text(ini_file, :save)

      assert written.include?("password = ENV['DB_POSTGRES_PASSWORD']\n"), written
      assert !written.include?('s3cret'), written
    end
  end

  def test_write_can_expand_env_references
    with_env_sample do |ini_file|
      written = written_text(ini_file, :write, :expand_env => true)

      assert written.include?("password = s3cret\n"), written
      assert written.include?("org_top = top\n"), written
      assert written.include?("port = 5432\n"), written
      assert !written.include?('ENV['), written
    end
  end

  def test_to_s_expands_env_references
    with_env_sample do |ini_file|
      text = ini_file.to_s

      assert text.include?("password = s3cret\n"), text
      assert text.include?("org_top = top\n"), text
      assert !text.include?('ENV['), text
    end
  end

  def test_write_keeps_embedded_env_references
    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      ini_file = IniFile.new(:content => "[paths]\nbin = ENV['INIFILE_TEST_ROOT']/bin\n")
      written  = written_text(ini_file)

      assert written.include?("bin = ENV['INIFILE_TEST_ROOT']/bin\n"), written
    end
  end

  def test_write_does_not_hide_changed_values
    content = <<-INI
[db]
replaced = ENV['INIFILE_TEST_SECRET']
mutated  = ENV['INIFILE_TEST_SECRET']
kept     = ENV['INIFILE_TEST_SECRET']
    INI

    with_env('INIFILE_TEST_SECRET' => 'abc') do
      ini_file = IniFile.new(:content => content)
      ini_file['db']['replaced'] = 'plain'
      ini_file['db']['mutated'] << 'def'

      written = written_text(ini_file)

      assert written.include?("replaced = plain\n"), written
      assert written.include?("mutated = abcdef\n"), written
      assert written.include?("kept = ENV['INIFILE_TEST_SECRET']\n"), written
    end
  end

  def test_write_after_replacing_or_deleting_a_section
    content = "[db]\nsecret = ENV['INIFILE_TEST_SECRET']\n"

    with_env('INIFILE_TEST_SECRET' => 'abc') do
      replaced = IniFile.new(:content => content)
      replaced['db'] = {'secret' => 'abc'}
      assert written_text(replaced).include?("secret = abc\n")

      deleted = IniFile.new(:content => content)
      deleted.delete_section('db')
      deleted['db']['secret'] = 'abc'
      assert written_text(deleted).include?("secret = abc\n")
    end
  end

  def test_write_after_merge_keeps_env_references_hidden
    with_env('INIFILE_TEST_SECRET' => 'abc') do
      base  = IniFile.new(:content => "[db]\nport = 1\nsecret = plain\n")
      other = IniFile.new(:content => "[db]\nsecret = ENV['INIFILE_TEST_SECRET']\n[extra]\ntoken = ENV['INIFILE_TEST_SECRET']\n")
      written = written_text(base.merge!(other))

      assert written.include?("port = 1\n"), written
      assert written.include?("secret = ENV['INIFILE_TEST_SECRET']\n"), written
      assert written.include?("token = ENV['INIFILE_TEST_SECRET']\n"), written
    end
  end

  def test_write_after_merge_overriding_an_env_reference
    content = "[db]\nsecret = ENV['INIFILE_TEST_SECRET']\n"

    with_env('INIFILE_TEST_SECRET' => 'abc') do
      from_ini = IniFile.new(:content => content)
      from_ini.merge!(IniFile.new(:content => "[db]\nsecret = abc\n"))
      assert written_text(from_ini).include?("secret = abc\n")

      from_hash = IniFile.new(:content => content)
      from_hash.merge!('db' => {'secret' => 'abc'})
      assert written_text(from_hash).include?("secret = abc\n")
    end
  end

  def test_write_without_env_expansion_has_no_references_to_hide
    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      ini_file = IniFile.new(:content => "[a]\nvalue = ENV['INIFILE_TEST_ROOT']\n", :env => false)
      written  = written_text(ini_file)

      assert written.include?("value = ENV['INIFILE_TEST_ROOT']\n"), written
    end
  end

  def test_dup_and_clone_keep_env_references_hidden
    with_env('INIFILE_TEST_SECRET' => 'abc') do
      ini_file = IniFile.new(:content => "[db]\nsecret = ENV['INIFILE_TEST_SECRET']\n")

      assert written_text(ini_file.dup).include?("secret = ENV['INIFILE_TEST_SECRET']\n")
      assert written_text(ini_file.clone).include?("secret = ENV['INIFILE_TEST_SECRET']\n")
    end
  end

  def test_changing_a_dup_does_not_change_how_the_original_is_written
    with_env('INIFILE_TEST_SECRET' => 'abc') do
      ini_file = IniFile.new(:content => "[db]\nsecret = ENV['INIFILE_TEST_SECRET']\n")
      copy = ini_file.dup
      copy['db']['secret'] = 'changed'

      assert written_text(copy).include?("secret = changed\n")
      assert written_text(ini_file).include?("secret = ENV['INIFILE_TEST_SECRET']\n")
    end
  end

  def test_merge_keeps_env_references_hidden_without_changing_the_original
    with_env('INIFILE_TEST_SECRET' => 'abc') do
      base  = IniFile.new(:content => "[db]\nsecret = ENV['INIFILE_TEST_SECRET']\n")
      other = IniFile.new(:content => "[db]\nsecret = abc\n[extra]\ntoken = ENV['INIFILE_TEST_SECRET']\n")

      written = written_text(base.merge(other))
      assert written.include?("secret = abc\n"), written
      assert written.include?("token = ENV['INIFILE_TEST_SECRET']\n"), written

      # the merge left the original alone
      assert written_text(base).include?("secret = ENV['INIFILE_TEST_SECRET']\n")
    end
  end

  def test_interpolation_of_earlier_values
    content = <<-INI
[env]
org_run = /efs/run
[app]
app = sample
[paths]
base = ${env:org_run}/${app:app}
    INI

    ini_file = IniFile.new(:content => content)
    assert_equal '/efs/run/sample', ini_file['paths']['base']
  end

  def test_interpolation_refers_to_any_earlier_section_including_the_current_one
    content = <<-INI
[my section.1]
dir = /srv
[b]
one = ${my section.1:dir}/x
two = ${b:one}/y
    INI

    ini_file = IniFile.new(:content => content)
    assert_equal '/srv/x',   ini_file['b']['one']
    assert_equal '/srv/x/y', ini_file['b']['two']
  end

  def test_interpolation_of_a_whole_value_keeps_its_type
    content = <<-INI
[db]
port  = 5432
debug = true
empty =
name  = abc
[copy]
port  = ${db:port}
debug = ${db:debug}
empty = ${db:empty}
name  = ${db:name}
mixed = port ${db:port} ${db:debug}${db:empty}x
    INI

    ini_file = IniFile.new(:content => content)
    assert_equal 5432, ini_file['copy']['port']
    assert_equal true, ini_file['copy']['debug']
    assert_nil         ini_file['copy']['empty']
    assert_equal 'abc', ini_file['copy']['name']
    assert_equal 'port 5432 truex', ini_file['copy']['mixed']

    # the copy is independent of the original
    ini_file['copy']['name'] << 'def'
    assert_equal 'abc', ini_file['db']['name']
  end

  def test_interpolation_of_a_variable_that_is_not_set_earlier_raises
    cases = {
      "[a]\nx = ${nope:y}\n"            => '${nope:y}',
      "[a]\ny = 1\nx = ${a:nope}\n"     => '${a:nope}',
      "[a]\nx = ${b:y}\n[b]\ny = 1\n"   => '${b:y}',
      "[a]\nx = ${a:x}\n"               => '${a:x}'
    }

    cases.each do |content, reference|
      error = assert_raise(IniFile::Error) { IniFile.new(:content => content) }
      assert error.message.include?(reference), error.message
    end
  end

  def test_interpolation_does_not_create_missing_sections
    hash   = Hash.new {|h,k| h[k] = Hash.new}
    parser = IniFile::Parser.new(hash, '=', ';#', 'global')

    assert_raise(IniFile::Error) { parser.parse("[a]\nx = ${nope:y}\n") }
    assert_equal %w[a], hash.keys
  end

  def test_interpolation_of_a_property_that_is_set_again
    ini_file = IniFile.new(:content => "[a]\nx = 1\nx = ${a:x}0\n")
    assert_equal '10', ini_file['a']['x']
  end

  def test_interpolation_and_env_references_in_one_value
    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      content = "[app]\nname = demo\n[paths]\nbin = ENV['INIFILE_TEST_ROOT']/${app:name}/bin\n"
      ini_file = IniFile.new(:content => content)

      assert_equal '/opt/app/demo/bin', ini_file['paths']['bin']
    end
  end

  def test_expanded_text_is_not_expanded_again
    vars = {'INIFILE_TEST_TEXT' => '${app:name}', 'INIFILE_TEST_ROOT' => '/opt/app'}

    with_env(vars) do
      content = <<-INI
[app]
name = demo
lit  = "ENV['INIFILE_TEST_ROOT']"
self = "${app:name}"
[p]
from_env  = ENV['INIFILE_TEST_TEXT']
from_lit  = ${app:lit}
from_self = x${app:self}
      INI

      ini_file = IniFile.new(:content => content)
      assert_equal '${app:name}',             ini_file['p']['from_env']
      assert_equal "ENV['INIFILE_TEST_ROOT']", ini_file['p']['from_lit']
      assert_equal 'x${app:name}',            ini_file['p']['from_self']
    end
  end

  def test_literal_text_around_an_interpolation_is_unescaped
    ini_file = IniFile.new(:content => "[a]\nx = 1\ny = ${a:x}\\tend\n")
    assert_equal "1\tend", ini_file['a']['y']
  end

  def test_interpolation_in_a_continued_value
    ini_file = IniFile.new(:content => "[a]\nx = abc\ny = ${a:x}\\\n/def\n")
    assert_equal 'abc/def', ini_file['a']['y']
  end

  def test_quoted_interpolation_is_literal
    ini_file = IniFile.new(:content => %Q{[a]\nx = 1\ny = "${a:x}"\n})
    assert_equal '${a:x}', ini_file['a']['y']
  end

  def test_interpolation_lookalikes_are_literal
    content = <<-INI
[a]
x      = 1
dollar = $a:x
nosec  = ${:x}
noname = ${a:}
colons = ${a:x:y}
empty  = ${}
open   = ${x
    INI

    ini_file = IniFile.new(:content => content)
    assert_equal '$a:x',    ini_file['a']['dollar']
    assert_equal '${:x}',   ini_file['a']['nosec']
    assert_equal '${a:}',   ini_file['a']['noname']
    assert_equal '${a:x:y}', ini_file['a']['colons']
    assert_equal '${}',     ini_file['a']['empty']
    assert_equal '${x',     ini_file['a']['open']
  end

  def test_interpolation_can_be_disabled
    ini_file = IniFile.new(
      :content     => "[a]\nx = 1\ny = ${a:x}\nz = ${nope:y}\n",
      :interpolate => false
    )

    assert_equal '${a:x}',    ini_file['a']['y']
    assert_equal '${nope:y}', ini_file['a']['z']
  end

  def test_interpolation_works_without_env_expansion
    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      ini_file = IniFile.new(
        :content => "[a]\nx = 1\ny = ${a:x}\nz = ENV['INIFILE_TEST_ROOT']\n",
        :env     => false
      )

      assert_equal 1, ini_file['a']['y']
      assert_equal "ENV['INIFILE_TEST_ROOT']", ini_file['a']['z']
    end
  end

  def test_write_keeps_interpolated_values_as_written
    content = <<-INI
[env]
org_run = /efs/run
[app]
app = sample
[paths]
base = ${env:org_run}/${app:app}
port = 5432
copy = ${paths:port}
    INI

    ini_file = IniFile.new(:content => content)
    written  = written_text(ini_file)

    assert written.include?("base = ${env:org_run}/${app:app}\n"), written
    assert written.include?("copy = ${paths:port}\n"), written
    assert_equal ini_file, IniFile.load('test/data/tmp.ini')
  end

  def test_write_does_not_keep_changed_or_replaced_interpolations
    ini_file = IniFile.new(:content => "[a]\nx = 1\nchanged = ${a:x}\nagain = ${a:x}\nagain = 2\n")
    ini_file['a']['changed'] = 'other'
    written = written_text(ini_file)

    assert written.include?("changed = other\n"), written
    assert written.include?("again = 2\n"), written
    assert !written.include?('${'), written
  end

  def test_write_can_expand_interpolations
    content = "[env]\norg_run = /efs/run\n[paths]\nbase = ${env:org_run}/x\ncopy = ${env:org_run}\n"
    ini_file = IniFile.new(:content => content)
    written  = written_text(ini_file, :write, :expand_env => true)

    assert written.include?("base = /efs/run/x\n"), written
    assert written.include?("copy = /efs/run\n"), written
    assert !written.include?('${'), written
  end

  def test_to_s_expands_interpolations
    ini_file = IniFile.new(:content => "[a]\nx = 1\ny = ${a:x}/z\n")
    assert ini_file.to_s.include?("y = 1/z\n"), ini_file.to_s
  end

  def test_write_does_not_leak_a_secret_through_an_interpolation
    content = <<-INI
[db]
user = dbuser
pw   = ENV['INIFILE_TEST_SECRET']
[conn]
url  = pg://${db:user}:${db:pw}@host
    INI

    with_env('INIFILE_TEST_SECRET' => 'hunter2') do
      ini_file = IniFile.new(:content => content)
      assert_equal 'pg://dbuser:hunter2@host', ini_file['conn']['url']

      written = written_text(ini_file)
      assert !written.include?('hunter2'), written
      assert written.include?("pw = ENV['INIFILE_TEST_SECRET']\n"), written
      assert written.include?("url = pg://${db:user}:${db:pw}@host\n"), written

      assert_equal 'pg://dbuser:hunter2@host', IniFile.load('test/data/tmp.ini')['conn']['url']
    end
  end

  def test_interpolation_without_a_section_refers_to_the_current_section
    content = <<-INI
[env]
org_run = /efs/run
[paths]
base          = ${env:org_run}/sample
data          = ${base}/data
result        = ${base}/res
prefix_result = res
[other]
base = /other
copy = ${base}
    INI

    ini_file = IniFile.new(:content => content)
    assert_equal '/efs/run/sample',      ini_file['paths']['base']
    assert_equal '/efs/run/sample/data', ini_file['paths']['data']
    assert_equal '/efs/run/sample/res',  ini_file['paths']['result']
    assert_equal 'res',                  ini_file['paths']['prefix_result']
    assert_equal '/other',               ini_file['other']['copy']
  end

  def test_interpolation_without_a_section_keeps_the_type_of_a_whole_value
    ini_file = IniFile.new(:content => "[db]\nport = 5432\nsame = ${port}\ntext = port ${port}\n")

    assert_equal 5432,        ini_file['db']['same']
    assert_equal 'port 5432', ini_file['db']['text']
  end

  def test_interpolation_without_a_section_needs_an_earlier_variable_in_the_section
    cases = {
      "[a]\nx = ${y}\n"             => '${y}',
      "[a]\nx = ${y}\ny = 1\n"      => '${y}',
      "[a]\ny = 1\n[b]\nx = ${y}\n" => '${y}',
      "[a]\nx = ${x}\n"             => '${x}',
      "x = ${y}\n"                  => '${y}'
    }

    cases.each do |content, reference|
      error = assert_raise(IniFile::Error) { IniFile.new(:content => content) }
      assert error.message.include?(reference), error.message
    end
  end

  def test_interpolation_without_a_section_does_not_create_sections
    hash   = Hash.new {|h,k| h[k] = Hash.new}
    parser = IniFile::Parser.new(hash, '=', ';#', 'global')

    assert_raise(IniFile::Error) { parser.parse("x = ${nope}\n") }
    assert_equal [], hash.keys
  end

  def test_interpolation_without_a_section_in_the_global_section
    ini_file = IniFile.new(:content => "one = 1\ntwo = ${one}0\n[a]\nthree = ${global:two}\n")

    assert_equal '10', ini_file['global']['two']
    assert_equal '10', ini_file['a']['three']
  end

  def test_interpolation_without_a_section_and_env_references_in_one_value
    with_env('INIFILE_TEST_ROOT' => '/opt/app') do
      content = "[p]\nname = demo\nbin = ENV['INIFILE_TEST_ROOT']/${name}/bin\n"
      ini_file = IniFile.new(:content => content)

      assert_equal '/opt/app/demo/bin', ini_file['p']['bin']
    end
  end

  def test_interpolation_without_a_section_can_be_quoted_or_disabled
    content = "[p]\nbase = /efs\ndata = \"${base}/data\"\n"

    assert_equal '${base}/data', IniFile.new(:content => content)['p']['data']

    ini_file = IniFile.new(:content => "[p]\nbase = /efs\ndata = ${base}/data\nlost = ${nope}\n",
                           :interpolate => false)
    assert_equal '${base}/data', ini_file['p']['data']
    assert_equal '${nope}',      ini_file['p']['lost']
  end

  def test_write_keeps_references_without_a_section
    ini_file = IniFile.new(:content => "[p]\nbase = /efs/run\ndata = ${base}/data\n")

    written = written_text(ini_file)
    assert written.include?("data = ${base}/data\n"), written
    assert_equal ini_file, IniFile.load('test/data/tmp.ini')

    written = written_text(ini_file, :write, :expand_env => true)
    assert written.include?("data = /efs/run/data\n"), written
  end
end

