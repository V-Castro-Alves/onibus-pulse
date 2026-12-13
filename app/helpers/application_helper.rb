module ApplicationHelper
  def render_assistant_markdown(text)
    blocks = text.to_s.gsub("\r\n", "\n").split(/\n{2,}/)
    rendered = blocks.filter_map do |block|
      lines = block.lines.map(&:rstrip).reject(&:blank?)
      next if lines.empty?

      if lines.all? { |line| line.match?(/\A\s*[-*]\s+/) }
        items = lines.map do |line|
          content_tag(:li, format_inline_markdown(line.sub(/\A\s*[-*]\s+/, "")))
        end
        content_tag(:ul, safe_join(items), class: "chat-list")
      else
        content_tag(:p, safe_join(lines.map { |line| format_inline_markdown(line) }, tag.br))
      end
    end

    safe_join(rendered)
  end

  private

  def format_inline_markdown(line)
    tokens = []
    remaining = line.to_s

    until remaining.empty?
      match = remaining.match(/\*\*(.+?)\*\*|`([^`]+)`/)
      unless match
        tokens << remaining
        break
      end

      tokens << match.pre_match unless match.pre_match.empty?
      tokens << if match[1]
        content_tag(:strong, match[1])
      else
        content_tag(:code, match[2], class: "chat-inline-code")
      end
      remaining = match.post_match
    end

    safe_join(tokens)
  end
end
