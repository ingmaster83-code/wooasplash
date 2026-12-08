# frozen_string_literal: true
# 우아물놀이: 해수욕장·물놀이장 × 지역 목록 페이지
require_relative 'cat_pages'

module WooaCatSite
  KINDS = {
    '전체' => ['all', '해수욕장·물놀이 명소'],
    '해수욕장' => ['beach', '해수욕장'],
    '물놀이' => ['pool', '물놀이장·워터파크']
  }.freeze

  def self.rows(site, file)
    path = File.join(site.source, file)
    File.exist?(path) ? JSON.parse(File.read(path, encoding: 'utf-8')).reject { |r| r['slug'].to_s.empty? } : []
  end

  def self.facts(lines)
    lines.empty? ? '' : %(<ul class="hub-facts">#{lines.map { |l| "<li>#{WooaHub.h(l)}</li>" }.join}</ul>)
  end

  class Generator < Jekyll::Generator
    safe true
    priority :low

    def generate(site)
      spots = site.data['splash_spots'].to_a.reject { |s| s['slug'].to_s.empty? }
      items = spots.map do |s|
        kind = s['kind'] == 'beach' ? '해수욕장' : '물놀이'
        over = s['overview'].to_s.gsub(/<[^>]+>/, ' ').gsub(/\s+/, ' ').strip
        { name: s['spotName'], url: "/spot/#{s['slug']}/", cats: ['전체', kind], sido: s['region'], city: s['city'].to_s,
          dong: '', addr: s['address'], phone: s['phone'].to_s, sub: s['kindLabel'].to_s, extra: over.empty? ? '' : "#{over[0, 120]}…" }
      end
      return if items.empty?

      builder = WooaCat::Builder.new(site, items, conf)
      n = builder.build
      site.pages.each do |page|
        next unless page.data['layout'].to_s.end_with?('region')

        sido = page.data['do_name'] || page.data['region'] || page.data['doShort']
        page.data['catLinks'] = builder.links_for(sido) if sido
      end
      Jekyll.logger.info 'CatGenerator:', "분류×지역 페이지 #{n}개"
    end

    private

    def conf
      {
        slugs: KINDS.to_h { |c, v| [c, v[0]] },
        labels: KINDS.to_h { |c, v| [c, v[1]] },
        title_tail: '위치·주차·이용시간',
        index_title: '지역별 해수욕장·물놀이장 찾기',
        index_lead: '해수욕장과 물놀이장을 시도와 시군구별로 볼 수 있습니다.',
        source: '한국관광공사 관광정보 기준입니다. 개장 기간과 이용 시간은 해마다 다르니 방문 전에 확인하세요.',
        stats: method(:stats),
        faq: [
          ['언제부터 개장하나요?', '해수욕장과 물놀이장의 개장 기간은 해마다, 지역마다 다릅니다. 관리 기관의 공지를 확인하세요.'],
          ['안전하게 즐기려면?', '안전요원이 있는 구역에서 이용하고, 아이는 보호자가 곁에서 지켜보세요.']
        ]
      }
    end

    def stats(list, _kind)
      kinds = WooaHub.tally(list.map { |i| i[:sub] })
      WooaCatSite.facts(kinds.size > 1 ? ["구성: #{kinds.map { |k, n| "#{k} #{WooaHub.comma(n)}곳" }.join(', ')}"] : [])
    end
  end
end
