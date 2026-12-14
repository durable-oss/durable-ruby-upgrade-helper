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
    # A callable object is already a valid scope body.
    assert_no_offense "LambdaScope", "scope :active, ActiveScope.new\n"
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
    # Only find_or_create_by_* had a bang form.
    assert_no_offense "DynamicFinders", "Post.find_all_by_title!(t)\n"
  end

  def test_finder_options
    assert_fix "FinderOptions", "Post.find(:first)\n", "Post.first\n"
    assert_no_fix "FinderOptions", "Post.find(:all, conditions: { a: 1 })\n"
    assert_no_fix "FinderOptions", "Post.all(order: \"id\")\n"
    assert_no_offense "FinderOptions", "Post.find(1)\nPost.first(3)\n"
    # An empty option hash has no relation chain to build.
    assert_no_fix "LambdaScope", "scope :everything, {}\n"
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
    assert_fix "ErrorsAppend", "record.errors[:name].push(\"bad\")\n", "record.errors.add(:name, \"bad\")\n"
    assert_no_fix "ErrorsAppend", "errors[:name].push(\"a\", \"b\")\n"
    assert_no_fix "ErrorsAppend", "errors[:name].unshift(\"first\")\n"
    assert_no_fix "ErrorsAppend", "errors[:name].concat([\"a\", \"b\"])\n"
    assert_no_offense "ErrorsAppend", "list[:a].push(1)\nerrors[:name].first\n"
    assert_no_fix "ErrorsAppend", "errors[:base] = :invalid\n"
    assert_no_fix "ErrorsAppend", "errors[:base] = [\"a\", \"b\"]\n"
  end

  def test_id_attribute_access
    assert_fix "IdAttributeAccess", "read_attribute(:id)\n", "id\n", unsafe: true
    assert_fix "IdAttributeAccess", "record.read_attribute(\"id\")\n", "record.id\n", unsafe: true
    assert_fix "IdAttributeAccess", "x = self[:id]\n", "x = id\n", unsafe: true
    assert_fix "IdAttributeAccess", "write_attribute(:id, uuid)\n", "self.id = uuid\n", unsafe: true
    assert_fix "IdAttributeAccess", "post.write_attribute(:id, 1) if new_record?\n",
               "post.id = 1 if new_record?\n", unsafe: true
    assert_fix "IdAttributeAccess", "self[:id] = uuid\n", "self.id = uuid\n", unsafe: true
    assert_fix "IdAttributeAccess", "log write_attribute(:id, v).to_s\n", "log (self.id = v).to_s\n", unsafe: true
    assert_fix "IdAttributeAccess", "write_attribute(:id, uuid)\n", "write_attribute(:id, uuid)\n"
    # read_attribute's block supplies a default for a missing attribute; dropping it would change behaviour.
    assert_no_fix "IdAttributeAccess", "read_attribute(:id) { |name| default_for(name) }\n"
    offenses = offenses_for("IdAttributeAccess", "read_attribute(:id)\nwrite_attribute(:id, 1)\n")
    assert_equal([%w[7.1 7.2], %w[8.2 9.0]], offenses.map { |o| [o.deprecated_in, o.removed_in] })
    assert_no_offense "IdAttributeAccess",
                      "read_attribute(:name)\nwrite_attribute(:name, 1)\nparams[:id]\nhash[:id] = 1\nread_attribute\n"
  end

  def test_where_blank_string_as_null
    source = "Post.where(deleted_at: \"\")\nUser.find_by(\"account_id\" => \"\", name: \"x\")\n" \
             "Item.exists?(published_on: \"\")\n"
    offenses = offenses_for("WhereBlankStringAsNull", source)
    assert_equal 3, offenses.size
    assert_match(/deleted_at: nil/, offenses.first.message)
    assert_fix "WhereBlankStringAsNull", source, source, unsafe: true
    assert_no_offense "WhereBlankStringAsNull",
                      "Post.where(title: \"\")\nPost.where(deleted_at: nil)\nPost.where.not(deleted_at: \"\")\n" \
                      "opts.merge(deleted_at: \"\")\n"
    assert_equal 1, offenses_for("WhereBlankStringAsNull", "Post.where({ user_id: \"\" })\n").size
    assert_no_offense "WhereBlankStringAsNull", "Post.where(column => \"\")\nPost.where(**conditions)\n"
  end

  def test_errors_hash_methods_from_6_1_list
    assert_fix "ErrorsHashMethods", "errors.each { |attr, msg| puts attr }\n",
               "errors.map { |error| [error.attribute, error.message] }.each { |attr, msg| puts attr }\n"
    assert_no_offense "ErrorsHashMethods", "errors.each { |error| puts error }\nlist.each { |a, b| }\n"
    source = "errors.messages[:a] = [\"x\"]\nerrors.messages[:a] << \"y\"\nerrors.details[:a].clear\nerrors.to_xml\n"
    assert_equal 4, offenses_for("ErrorsHashMethods", source).size
    assert_no_offense "ErrorsHashMethods", "x = errors.messages[:a]\nhash[:a] << 1\n"
    assert_no_offense "ErrorsHashMethods", "errors.each { p _1 }\nerrors.each(&:full_message)\n"
    assert_no_offense "ErrorsHashMethods", "inbox.messages[:new] << mail\nlog.details[:step] = 1\n"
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
    assert_no_offense "EnumKeywordArguments", "enum \"status\" => [:a, :b]\nenum **definitions\nenum _prefix: true\n"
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

  def test_lambda_scope_option_hash_with_an_extension_block
    assert_fix "LambdaScope", "scope :recent, :order => \"created_at DESC\" do\n  def x; end\nend\n",
               "scope :recent, -> { order(\"created_at DESC\") } do\n  def x; end\nend\n"
    assert_fix "LambdaScope", "scope(:recent, :limit => 5) { def x; end }\n",
               "scope(:recent, -> { limit(5) }) { def x; end }\n"
    assert_no_fix "LambdaScope", "default_scope(:order => \"x\") { where(a: 1) }\n"
  end

  def test_base_config_moved
    assert_fix "BaseConfigMoved", "ActiveRecord::Base.default_timezone = :utc\n",
               "ActiveRecord.default_timezone = :utc\n", path: "config/application.rb"
    assert_no_offense "BaseConfigMoved", "ActiveRecord::Base.logger = x\n", path: "config/application.rb"
    assert_fix "BaseConfigMoved", "ActiveRecord::Base.queues = { a: :b }\n", "ActiveRecord.queues = { a: :b }\n"
    assert_fix "BaseConfigMoved", "::ActiveRecord::Base.schema_format = :sql\n", "::ActiveRecord.schema_format = :sql\n"
    offense = offenses_for("BaseConfigMoved", "ActiveRecord::Base.default_timezone = :utc\n").first
    assert_equal ["7.0", "7.1"], [offense.deprecated_in, offense.removed_in]
  end

  def test_errors_to_h_and_slice
    assert_fix "ErrorsHashMethods", "errors.to_h\n", "errors.to_hash\n"
    assert_equal ["`errors.slice!` was deprecated in Rails 6.1."],
                 offenses_for("ErrorsHashMethods", "errors.slice!(:a)\n").map(&:message)
  end

  def test_where_literal_condition_integer
    assert_fix "WhereLiteralCondition", "Post.where(1)\n", "Post.all\n"
    assert_fix "WhereLiteralCondition", "posts = where(1)\n", "posts = all\n"
    assert_fix "WhereLiteralCondition", "Post.where(-1).order(:id)\n", "Post.all.order(:id)\n"
    assert_fix "WhereLiteralCondition", "scope&.where(0)\n", "scope&.none\n"
  end

  def test_where_literal_condition_float_and_constants
    assert_fix "WhereLiteralCondition", "Post.where(1.5)\n", "Post.all\n"
    assert_fix "WhereLiteralCondition", "Post.where(0.0)\n", "Post.none\n"
    assert_fix "WhereLiteralCondition", "Post.where(Math::PI)\n", "Post.all\n"
    assert_fix "WhereLiteralCondition", "Post.where(::Math::E)\n", "Post.all\n"
  end

  def test_where_literal_condition_not
    assert_fix "WhereLiteralCondition", "Post.where.not(1)\n", "Post.none\n"
    assert_fix "WhereLiteralCondition", "Post.where.not(0)\n", "Post.all\n"
  end

  def test_where_literal_condition_versions
    integer = offenses_for("WhereLiteralCondition", "Post.where(1)\n").first
    assert_equal "5.0", integer.lifecycle.removed_in
    float = offenses_for("WhereLiteralCondition", "Post.where(1.5)\n").first
    assert_equal "4.2", float.lifecycle.removed_in
  end

  def test_where_literal_condition_true_and_symbol_report_only
    assert_no_fix "WhereLiteralCondition", "Post.where(true)\n"
    assert_no_fix "WhereLiteralCondition", "Post.where.not(true)\n"
    assert_no_fix "WhereLiteralCondition", "Post.where(:published)\n"
    message = offenses_for("WhereLiteralCondition", "Post.where(:published)\n").first.message
    assert_includes message, "where(published: true)"
  end

  def test_where_literal_condition_leaves_supported_arguments
    assert_no_offense "WhereLiteralCondition", <<~RUBY
      Post.where(nil)
      Post.where(false)
      Post.where("1")
      Post.where(["a = ?", 1])
      Post.where(id: 1)
      Post.where(id)
      Post.where(1, 2)
      Post.where(Math::SQRT_TWO)
      Post.where { 1 }
      Post.where.not(id: 1)
      Post.where(a: 1).not(1)
    RUBY
  end
end
