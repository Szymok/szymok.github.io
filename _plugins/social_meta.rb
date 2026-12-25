# frozen_string_literal: true

# `title: blank` is a theme contract (bold first name in the navbar), but jekyll-feed prints it literally.
Jekyll::Hooks.register :pages, :post_render do |page|
  next unless page.url == "/feed.xml" && page.site.config["title"] == "blank"

  name = page.site.config.values_at("first_name", "last_name").join(" ")
  page.output = page.output.sub('<title type="html">blank</title>', %(<title type="html">#{name}</title>))
end

# Link preview card from bin/og_images.py, when the post has one and does not set its own.
Jekyll::Hooks.register :posts, :pre_render do |post|
  card = "/assets/img/og/#{post.basename_without_ext}.png"
  post.data["og_image"] ||= card if File.exist?(File.join(post.site.source, card))
end
