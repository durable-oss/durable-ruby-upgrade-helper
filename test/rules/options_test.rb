# frozen_string_literal: true

require "test_helper"

class OptionsTest < Minitest::Test
  CONFIG = "config/environments/production.rb"

  def test_retry_on_exponentially_longer
    assert_fix "RetryOnExponentiallyLonger", "retry_on Timeout::Error, wait: :exponentially_longer, attempts: 5\n",
               "retry_on Timeout::Error, wait: :polynomially_longer, attempts: 5\n", path: "app/jobs/x_job.rb"
    assert_no_offense "RetryOnExponentiallyLonger", "retry_on E, wait: 5.seconds\nretry_on E\n", path: "app/jobs/x_job.rb"
  end

  def test_cache_store_pool_options
    assert_fix "CacheStorePoolOptions",
               "config.cache_store = :redis_cache_store, { url: u, pool_size: 5, pool_timeout: 2 }\n",
               "config.cache_store = :redis_cache_store, { url: u, pool: { size: 5, timeout: 2 } }\n", path: CONFIG
    assert_fix "CacheStorePoolOptions", "config.cache_store = :mem_cache_store, \"h\", { :pool_size => 5 }\n",
               "config.cache_store = :mem_cache_store, \"h\", { :pool => { size: 5 } }\n", path: CONFIG
    assert_no_offense "CacheStorePoolOptions", "config.cache_store = :redis_cache_store, { pool: { size: 5 } }\n",
                      path: CONFIG
    assert_fix "CacheStorePoolOptions", "ActiveSupport::Cache.lookup_store(:redis_cache_store, pool_size: 5)\n",
               "ActiveSupport::Cache.lookup_store(:redis_cache_store, pool: { size: 5 })\n", path: CONFIG
    # With pool: already present the old keys are a merge for a person to do.
    assert_no_offense "CacheStorePoolOptions", "config.cache_store = :redis_cache_store, { pool: false, pool_size: 5 }\n",
                      path: CONFIG
  end

  def test_class_name_constant
    assert_fix "ClassNameConstant", "has_many :posts, class_name: Blog::Post, dependent: :destroy\n",
               "has_many :posts, class_name: \"Blog::Post\", dependent: :destroy\n"
    assert_no_offense "ClassNameConstant", "belongs_to :author, class_name: \"User\"\nbelongs_to :x, class_name: X.name\n" \
                                           "has_many :posts\n"
  end

  def test_string_callback_conditions
    assert_fix "StringCallbackConditions", "before_save :x, if: \"published? && dirty?\"\n",
               "before_save :x, if: -> { published? && dirty? }\n"
    assert_fix "StringCallbackConditions", "validates :n, presence: true, unless: [\"draft?\", :y]\n",
               "validates :n, presence: true, unless: [-> { draft? }, :y]\n"
    assert_no_offense "StringCallbackConditions", "before_save :x, if: :y?\nlink_to \"a\", b, if: \"c\"\n"
  end
end
