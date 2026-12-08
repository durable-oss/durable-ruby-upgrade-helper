# frozen_string_literal: true

class ErbTest < Minitest::Test
  VIEW = "app/views/posts/show.html.erb"

  def test_transform_keeps_offsets_and_parses
    template = "<h1>Ünï <%= @post.title %></h1>\n<%# note %>\n<% if a -%>\n  <%== raw %>\n<% end %>\n<%%= lit %>\n"
    ruby = DurableRailsUpgradeHelper::Erb.to_ruby(template)
    assert_equal template.bytesize, ruby.bytesize
    assert_empty Prism.parse(ruby).errors
    refute_includes ruby, "note"
    refute_includes ruby, "lit"
  end

  def test_fixes_apply_to_templates
    source = "<p><%= post.created_at.to_s(:short) %></p>\n<%= link_to \"Delete\", post, confirm: \"Sure?\" %>\n"
    assert_fix "ToFormattedString", source, source.sub("to_s(:short)", "to_fs(:short)"), path: VIEW
    assert_fix "ConfirmToData", source, source.sub("confirm: \"Sure?\"", "data: { confirm: \"Sure?\" }"), path: VIEW
  end

  def test_disable_comment_in_templates
    source = "<%= x.to_s(:db) %> <%# rails-upgrade-helper:disable %>\n"
    assert_no_offense "ToFormattedString", source, path: VIEW
  end

  def test_rules_scoped_to_ruby_paths_skip_templates
    assert_no_offense "ParamsExpect", "<% params.require(:a).permit(:b) %>\n", path: VIEW
  end
end
