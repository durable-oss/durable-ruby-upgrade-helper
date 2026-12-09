# frozen_string_literal: true

class ActiveRecordRulesTest < Minitest::Test
  def test_application_record_without_base_class_reports_only
    assert_no_fix "ActiveRecord/ApplicationRecord", "class Post < ActiveRecord::Base\nend\n", path: "app/models/post.rb"
  end

  def test_application_record_fix_when_base_class_exists
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p("#{dir}/app/models")
      File.write("#{dir}/app/models/application_record.rb", "")
      assert_fix "ActiveRecord/ApplicationRecord", "class Post < ::ActiveRecord::Base\nend\n",
                 "class Post < ApplicationRecord\nend\n", path: "#{dir}/app/models/post.rb"
    end
  end

  def test_application_record_itself_is_ignored
    assert_no_offense "ActiveRecord/ApplicationRecord", "class ApplicationRecord < ActiveRecord::Base\nend\n",
                      path: "app/models/application_record.rb"
  end

  def test_application_record_outside_models_is_ignored
    assert_no_offense "ActiveRecord/ApplicationRecord", "class Post < ActiveRecord::Base\nend\n", path: "lib/post.rb"
  end

  def test_update_attributes_is_unsafe
    assert_fix "UpdateAttributes", "post.update_attributes!(a: 1)\n", "post.update!(a: 1)\n", unsafe: true
    assert_fix "UpdateAttributes", "post.update_attributes(a: 1)\n", "post.update_attributes(a: 1)\n"
  end

  def test_belongs_to_required
    assert_fix "BelongsToRequired", "belongs_to :user, required: true\n", "belongs_to :user\n"
    assert_fix "BelongsToRequired", "belongs_to :user, required: true, touch: true\n",
               "belongs_to :user, touch: true\n"
    assert_fix "BelongsToRequired", "belongs_to :user, touch: true, required: false\n",
               "belongs_to :user, touch: true, optional: true\n"
  end

  def test_belongs_to_required_dynamic_value_reports_only
    assert_no_fix "BelongsToRequired", "belongs_to :user, required: flag\n"
  end

  def test_lambda_scope
    assert_fix "LambdaScope", "scope :live, where(live: true).order(:id)\n",
               "scope :live, -> { where(live: true).order(:id) }\n"
    assert_no_offense "LambdaScope", "scope :live, -> { where(live: true) }\nscope :x, lambda { all }\n"
    assert_fix "LambdaScope", "default_scope where(deleted: false)\n", "default_scope -> { where(deleted: false) }\n"
    assert_no_offense "LambdaScope", "default_scope { where(a: 1) }\ndefault_scope -> { all }\n"
  end

  def test_dynamic_finders
    assert_fix "DynamicFinders", "Post.find_all_by_title(t)\n", "Post.where(title: t)\n"
    assert_fix "DynamicFinders", "Post.find_last_by_user_id_and_state(u, \"x\")\n",
               "Post.where(user_id: u, state: \"x\").last\n"
    assert_fix "DynamicFinders", "Tag.find_or_create_by_name!(n)\n", "Tag.find_or_create_by!(name: n)\n"
    assert_fix "DynamicFinders", "Tag.find_or_initialize_by_name n\n", "Tag.find_or_initialize_by(name: n)\n"
  end

  def test_dynamic_finder_argument_mismatch_reports_only
    assert_no_fix "DynamicFinders", "Post.find_all_by_title(t, order: :id)\n"
  end

  def test_find_by_is_still_supported
    assert_no_offense "DynamicFinders", "Post.find_by_title(t)\nPost.find_or_create_by(title: t)\n"
  end

  def test_finder_options
    assert_fix "FinderOptions", "Post.find(:first)\n", "Post.first\n"
    assert_no_fix "FinderOptions", "Post.find(:all, conditions: { a: 1 })\n"
    assert_no_fix "FinderOptions", "Post.all(order: \"id\")\n"
    assert_no_offense "FinderOptions", "Post.find(1)\nPost.first(3)\n"
  end

  def test_attr_accessible
    assert_equal 2, offenses_for("AttrAccessible", "attr_accessible :a\nattr_protected :b\n").size
  end

  def test_migration_version
    assert_fix "MigrationVersion", "class AddX < ActiveRecord::Migration\nend\n",
               "class AddX < ActiveRecord::Migration[4.2]\nend\n", path: "db/migrate/1_add_x.rb"
    assert_no_offense "MigrationVersion", "class AddX < ActiveRecord::Migration[7.1]\nend\n",
                      path: "db/migrate/1_add_x.rb"
  end

  def test_errors_append
    assert_fix "ErrorsAppend", "errors[:base] << \"nope\"\n", "errors.add(:base, \"nope\")\n"
    assert_fix "ErrorsAppend", "record.errors[attr] << msg\n", "record.errors.add(attr, msg)\n"
    assert_no_fix "ErrorsAppend", "errors[:base] << :invalid\n"
    assert_no_offense "ErrorsAppend", "list[:a] << 1\n"
  end

  def test_errors_hash_methods_from_6_1_list
    assert_fix "ErrorsHashMethods", "errors.each { |attr, msg| puts attr }\n",
               "errors.map { |error| [error.attribute, error.message] }.each { |attr, msg| puts attr }\n"
    assert_no_offense "ErrorsHashMethods", "errors.each { |error| puts error }\nlist.each { |a, b| }\n"
    source = "errors.messages[:a] = [\"x\"]\nerrors.messages[:a] << \"y\"\nerrors.details[:a].clear\nerrors.to_xml\n"
    assert_equal 4, offenses_for("ErrorsHashMethods", source).size
    assert_no_offense "ErrorsHashMethods", "x = errors.messages[:a]\nhash[:a] << 1\n"
  end

  def test_errors_add_on
    assert_equal 1, offenses_for("ErrorsAddOn", "errors.add_on_blank(:name)\n").size
    assert_equal 2, offenses_for("ErrorsAddOn", "errors.get(:a)\nrecord.errors.set(:a, [\"x\"])\n").size
    assert_no_offense "ErrorsAddOn", "cache.get(:a)\nset(:a, 1)\n"
  end

  def test_enum_keyword_arguments
    assert_fix "EnumKeywordArguments", "enum status: [:a, :b], _prefix: true, _default: :a\n",
               "enum :status, [:a, :b], prefix: true, default: :a\n"
  end

  def test_enum_with_several_definitions_splits
    assert_fix "EnumKeywordArguments", "  enum status: [:a], kind: { x: 1 }\n",
               "  enum :status, [:a]\n  enum :kind, { x: 1 }\n"
  end

  def test_enum_positional_is_ignored
    assert_no_offense "EnumKeywordArguments", "enum :status, [:a, :b], prefix: true\n"
  end

  def test_serialize_coder
    assert_fix "SerializeCoder", "serialize :prefs, JSON\n", "serialize :prefs, coder: JSON\n"
    assert_fix "SerializeCoder", "serialize :tags, Array\n", "serialize :tags, type: Array\n"
    assert_no_fix "SerializeCoder", "serialize :data, MyCoder\n"
    assert_no_offense "SerializeCoder", "serialize :prefs, coder: JSON\nserialize :prefs\n"
  end

  def test_lambda_scope_option_hashes
    assert_fix "LambdaScope", "default_scope :order => 'posts.published_at DESC, posts.id DESC'\n",
               "default_scope { order('posts.published_at DESC, posts.id DESC') }\n"
    assert_fix "LambdaScope", "default_scope(:conditions => { :hidden => false }, :include => [:author, :tags])\n",
               "default_scope { where(:hidden => false).includes(:author, :tags) }\n"
    assert_fix "LambdaScope", "scope :recent, :conditions => [\"created_at > ?\", 1.week.ago], :limit => 5\n",
               "scope :recent, -> { where(\"created_at > ?\", 1.week.ago).limit(5) }\n"
    assert_no_fix "LambdaScope", "default_scope :order => 'x', :extend => Paging\n"
    assert_no_offense "LambdaScope", "default_scope { order(:x) }\nscope :a, -> { where(b: 1) }\n"
  end

  def test_base_config_moved
    assert_fix "BaseConfigMoved", "ActiveRecord::Base.default_timezone = :utc\n",
               "ActiveRecord.default_timezone = :utc\n", path: "config/application.rb"
    assert_no_offense "BaseConfigMoved", "ActiveRecord::Base.logger = x\n", path: "config/application.rb"
    assert_fix "BaseConfigMoved", "ActiveRecord::Base.queues = { a: :b }\n", "ActiveRecord.queues = { a: :b }\n"
    offense = offenses_for("BaseConfigMoved", "ActiveRecord::Base.default_timezone = :utc\n").first
    assert_equal ["7.0", "7.1"], [offense.deprecated_in, offense.removed_in]
  end

  def test_errors_to_h_and_slice
    assert_fix "ErrorsHashMethods", "errors.to_h\n", "errors.to_hash\n"
    assert_equal ["`errors.slice!` was deprecated in Rails 6.1."],
                 offenses_for("ErrorsHashMethods", "errors.slice!(:a)\n").map(&:message)
  end
end
