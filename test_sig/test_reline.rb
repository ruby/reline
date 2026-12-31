# frozen_string_literal: true

require 'reline'
require 'tmpdir'
require 'test/unit'
require 'rbs/unit_test'

module RelineSigTestHelper
  def setup
    super
    @inputrc_backup = ENV['INPUTRC']
    ENV['INPUTRC'] = File.join(Dir.tmpdir, 'reline-sig-test-no-inputrc')
    @input_r, @input_w = IO.pipe
    @output_r, @output_w = IO.pipe
    @drain = Thread.new { @output_r.read }
    Reline.input = @input_r
    Reline.output = @output_w
  end

  def teardown
    Reline.input = STDIN
    Reline.output = STDOUT
    [@input_r, @input_w, @output_w].each { |io| io.close unless io.closed? }
    @drain.join
    @output_r.close
    Reline.completion_proc = nil
    Reline.prompt_proc = nil
    Reline.auto_indent_proc = nil
    Reline.output_modifier_proc = nil
    Reline.pre_input_hook = nil
    Reline.dig_perfect_match_proc = nil
    ENV['INPUTRC'] = @inputrc_backup
    super
  end

  def feed(str)
    @input_w.write(str)
    @input_w.flush
  end
end

class RelineSingletonTest < Test::Unit::TestCase
  include RBS::UnitTest::TypeAssertions
  include RelineSigTestHelper

  library 'reline'
  testing 'singleton(::Reline)'

  def test_readline
    feed("abc\n")
    assert_send_type '(String, bool) -> String',
                     Reline, :readline, '> ', true
    feed("def\n")
    assert_send_type '(prompt: String, add_history: bool, rprompt: String) -> String',
                     Reline, :readline, prompt: '> ', add_history: false, rprompt: '[r]'
    @input_w.close
    assert_send_type '(String) -> nil',
                     Reline, :readline, '> '
  end

  def test_readmultiline
    feed("a\nb;\n")
    assert_send_type '(String, bool) { (String) -> bool } -> String',
                     Reline, :readmultiline, '> ', true do |input| input.end_with?(";\n") end
    feed("x\n")
    assert_send_type '(prompt: String) { (String) -> bool } -> String',
                     Reline, :readmultiline, prompt: '> ' do |_input| true end
  end

  def test_completion_proc
    assert_send_type '(^(String) -> Array[String]) -> ^(String) -> Array[String]',
                     Reline, :completion_proc=, ->(target) { [target] }
    assert_send_type '() -> ^(String) -> Array[String]',
                     Reline, :completion_proc
    assert_send_type '(^(String, String, String) -> Array[String]) -> ^(String, String, String) -> Array[String]',
                     Reline, :completion_proc=, ->(target, pre, post) { [target, pre, post] }
    assert_send_type '(nil) -> nil',
                     Reline, :completion_proc=, nil
    assert_send_type '() -> nil',
                     Reline, :completion_proc
  end

  def test_completion_append_character
    assert_send_type '(String) -> String',
                     Reline, :completion_append_character=, ' '
    assert_send_type '() -> String',
                     Reline, :completion_append_character
    assert_send_type '(nil) -> nil',
                     Reline, :completion_append_character=, nil
    assert_send_type '() -> nil',
                     Reline, :completion_append_character
  end

  def test_characters
    %i[
      basic_word_break_characters completer_word_break_characters
      basic_quote_characters completer_quote_characters
      filename_quote_characters special_prefixes
    ].each do |name|
      value = Reline.public_send(name)
      assert_send_type '() -> String',
                       Reline, name
      assert_send_type '(String) -> String',
                       Reline, :"#{name}=", value
    end
  end

  def test_completion_case_fold
    assert_send_type '(bool) -> bool',
                     Reline, :completion_case_fold=, true
    assert_send_type '() -> bool',
                     Reline, :completion_case_fold
    assert_send_type '(nil) -> nil',
                     Reline, :completion_case_fold=, nil
  end

  def test_autocompletion
    assert_send_type '(bool) -> bool',
                     Reline, :autocompletion=, true
    assert_send_type '() -> bool',
                     Reline, :autocompletion
    Reline.autocompletion = false
  end

  def test_procs
    assert_send_type '(^(Array[String]) -> Array[String]) -> ^(Array[String]) -> Array[String]',
                     Reline, :prompt_proc=, ->(lines) { lines.map { '> ' } }
    assert_send_type '() -> ^(Array[String]) -> Array[String]',
                     Reline, :prompt_proc
    assert_send_type '(^(Array[String], Integer, Integer, bool) -> Integer) -> ^(Array[String], Integer, Integer, bool) -> Integer',
                     Reline, :auto_indent_proc=, ->(_lines, _index, _pointer, _newline) { 2 }
    assert_send_type '() -> ^(Array[String], Integer, Integer, bool) -> Integer',
                     Reline, :auto_indent_proc
    assert_send_type '(^(String, complete: bool) -> String) -> ^(String, complete: bool) -> String',
                     Reline, :output_modifier_proc=, ->(output, complete:) { output }
    assert_send_type '() -> ^(String, complete: bool) -> String',
                     Reline, :output_modifier_proc
    assert_send_type '(^() -> void) -> ^() -> void',
                     Reline, :pre_input_hook=, -> {}
    assert_send_type '() -> ^() -> void',
                     Reline, :pre_input_hook
    assert_send_type '(^(String) -> void) -> ^(String) -> void',
                     Reline, :dig_perfect_match_proc=, ->(_matched) {}
    assert_send_type '() -> ^(String) -> void',
                     Reline, :dig_perfect_match_proc
  end

  def test_editing_mode
    assert_send_type '() -> nil',
                     Reline, :vi_editing_mode
    assert_send_type '() -> bool',
                     Reline, :vi_editing_mode?
    assert_send_type '() -> nil',
                     Reline, :emacs_editing_mode
    assert_send_type '() -> bool',
                     Reline, :emacs_editing_mode?
  end

  def test_io
    assert_send_type '(IO) -> IO',
                     Reline, :input=, @input_r
    assert_send_type '(IO) -> IO',
                     Reline, :output=, @output_w
  end

  def test_screen
    assert_send_type '() -> [Integer, Integer]',
                     Reline, :get_screen_size
    assert_send_type '() -> Integer',
                     Reline, :ambiguous_width
  end

  def test_line_editing
    test = self
    Reline.pre_input_hook = lambda do
      test.assert_send_type '(String) -> singleton(Reline)',
                            Reline, :insert_text, 'hello world'
      test.assert_send_type '() -> String',
                            Reline, :line_buffer
      test.assert_send_type '() -> Integer',
                            Reline, :point
      test.assert_send_type '(Integer) -> Integer',
                            Reline, :point=, 2
      test.assert_send_type '(Integer, Integer) -> void',
                            Reline, :delete_text, 0, 1
      test.assert_send_type '() -> void',
                            Reline, :redisplay
      test.assert_send_type '() -> bool',
                            Reline, :eof?
      test.assert_send_type '() -> nil',
                            Reline, :completion_quote_character
    end
    feed("\n")
    Reline.readline('> ')
  end

  def test_ungetc
    assert_send_type '(Integer) -> void',
                     Reline, :ungetc, 'z'.ord
  end
end

class RelineHistoryTest < Test::Unit::TestCase
  include RBS::UnitTest::TypeAssertions

  library 'reline'
  testing '::Reline::History'

  def history
    Reline::History.new(Reline::Config.new).tap { |h| h.push('a', 'b', 'c') }
  end

  def test_push
    assert_send_type '(String, String) -> Reline::History',
                     history, :push, 'd', 'e'
    assert_send_type '(String) -> Reline::History',
                     history, :<<, 'd'
  end

  def test_aref
    assert_send_type '(Integer) -> String',
                     history, :[], 0
    assert_send_type '(Range[Integer]) -> Array[String]',
                     history, :[], 0..1
  end

  def test_aset
    assert_send_type '(Integer, String) -> String',
                     history, :[]=, 0, 'x'
  end

  def test_delete_at
    assert_send_type '(Integer) -> String',
                     history, :delete_at, 0
  end

  def test_concat
    assert_send_type '(Array[String]) -> Array[Array[String]]',
                     history, :concat, ['d']
  end

  def test_to_s
    assert_send_type '() -> String',
                     history, :to_s
  end
end

class RelineKeyTest < Test::Unit::TestCase
  include RBS::UnitTest::TypeAssertions

  library 'reline'
  testing '::Reline::Key'

  def test_match?
    key = Reline::Key.new('a', :ed_insert, false)
    assert_send_type '(Symbol) -> bool',
                     key, :match?, :ed_insert
    assert_send_type '(Symbol) -> nil',
                     Reline::Key.new(nil, nil, false), :match?, :ed_insert
  end
end

class RelineKeySingletonTest < Test::Unit::TestCase
  include RBS::UnitTest::TypeAssertions

  library 'reline'
  testing 'singleton(::Reline::Key)'

  def test_new
    assert_send_type '(String, Symbol, bool) -> Reline::Key',
                     Reline::Key, :new, 'a', :ed_insert, false
  end
end

class RelineConfigTest < Test::Unit::TestCase
  include RBS::UnitTest::TypeAssertions

  library 'reline'
  testing '::Reline::Config'

  def test_editing_mode_is?
    assert_send_type '(Symbol) -> bool',
                     Reline::Config.new, :editing_mode_is?, :emacs
  end

  def test_read
    Dir.mktmpdir do |dir|
      path = File.join(dir, 'inputrc')
      File.write(path, "set editing-mode vi\n")
      assert_send_type '(String) -> Reline::Config',
                       Reline::Config.new, :read, path
    end
  end

  def test_loaded?
    assert_send_type '() -> bool',
                     Reline::Config.new, :loaded?
  end

  def test_attributes
    config = Reline::Config.new
    assert_send_type '() -> Integer',
                     config, :history_size
    assert_send_type '(Integer) -> Integer',
                     config, :history_size=, 100
    assert_send_type '() -> Integer',
                     config, :keyseq_timeout
    assert_send_type '() -> bool',
                     config, :autocompletion
  end
end

class RelineFaceSingletonTest < Test::Unit::TestCase
  include RBS::UnitTest::TypeAssertions

  library 'reline'
  testing 'singleton(::Reline::Face)'

  def test_truecolor?
    assert_send_type '() -> bool',
                     Reline::Face, :truecolor?
  end

  def test_configs
    assert_send_type '() -> Hash[Symbol, Hash[Symbol, Hash[Symbol, Symbol | String]]]',
                     Reline::Face, :configs
  end
end
