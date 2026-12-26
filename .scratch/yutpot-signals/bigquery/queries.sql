-- GA4가 내보낸 원본을 읽는 질의. `PROJECT`와 `analytics_ID`를 실제 이름으로 바꾸고 하나씩 실행한다.
-- 날짜 범위를 꼭 넣는다. 읽는 양에 따라 무료 한도(한 달 1 TiB)가 줄어든다.

-- 1. 첫날의 깔때기: 처음 연 사람 가운데 던지고, 끝내고, 다시 벌인 사람
SELECT
  COUNT(DISTINCT user_pseudo_id) AS people,
  COUNT(DISTINCT IF(event_name = 'match_start', user_pseudo_id, NULL)) AS started,
  COUNT(DISTINCT IF(event_name = 'throw_made', user_pseudo_id, NULL)) AS threw,
  COUNT(DISTINCT IF(event_name = 'match_end', user_pseudo_id, NULL)) AS finished,
  COUNT(DISTINCT IF(event_name = 'match_start'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'source') = 'again', user_pseudo_id, NULL)) AS played_again
FROM `PROJECT.analytics_ID.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20270115' AND '20270214'
  AND event_timestamp - user_first_touch_timestamp < 24 * 60 * 60 * 1000000;

-- 2. 무엇으로 던지고, 얼마나 못 읽나
SELECT
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'means') AS means,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'place') AS place,
  COUNTIF(event_name = 'throw_made') AS made,
  COUNTIF(event_name = 'throw_missed') AS missed,
  ROUND(SAFE_DIVIDE(COUNTIF(event_name = 'throw_missed'), COUNT(*)), 3) AS missed_rate
FROM `PROJECT.analytics_ID.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20270115' AND '20270214' AND event_name IN ('throw_made', 'throw_missed')
GROUP BY means, place ORDER BY made DESC;

-- 3. AirPods을 고른 사람이 어디서 막히나
WITH people AS (
  SELECT user_pseudo_id,
    LOGICAL_OR(event_name = 'airpods_ready') AS worked,
    ARRAY_AGG(DISTINCT IF(event_name = 'airpods_trouble',
      (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'reason'), NULL) IGNORE NULLS) AS reasons
  FROM `PROJECT.analytics_ID.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20270115' AND '20270214' AND event_name IN ('airpods_ready', 'airpods_trouble')
  GROUP BY user_pseudo_id
)
SELECT reason, COUNT(*) AS people, COUNTIF(worked) AS worked_in_the_end
FROM people, UNNEST(reasons) AS reason
GROUP BY reason ORDER BY people DESC;

-- 4. 판의 설정에 따라 끝까지 가나, 얼마나 걸리나
WITH matches AS (
  SELECT user_pseudo_id, event_name, event_timestamp,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'piece_count') AS pieces,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'side_count') AS sides,
    LEAD(event_name) OVER next AS next_event,
    LEAD(event_timestamp) OVER next AS next_time
  FROM `PROJECT.analytics_ID.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20270115' AND '20270214'
    AND event_name IN ('match_start', 'match_end', 'match_leave', 'match_give_up')
  WINDOW next AS (PARTITION BY user_pseudo_id ORDER BY event_timestamp)
)
SELECT pieces, sides, COUNT(*) AS started,
  ROUND(COUNTIF(next_event = 'match_end') / COUNT(*), 3) AS finished_in_one_go,
  ROUND(APPROX_QUANTILES(IF(next_event = 'match_end', (next_time - event_timestamp) / 60000000, NULL), 2 IGNORE NULLS)[SAFE_OFFSET(1)], 1) AS median_minutes
FROM matches WHERE event_name = 'match_start'
GROUP BY pieces, sides ORDER BY started DESC;

-- 5. 책마다 몇 명이 끝까지 보나
SELECT
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'book') AS book,
  COUNT(DISTINCT user_pseudo_id) AS readers,
  ROUND(AVG((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'furthest_scene')
    / (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'scene_count')), 2) AS part_seen
FROM `PROJECT.analytics_ID.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20270115' AND '20270214' AND event_name = 'book_close'
GROUP BY book ORDER BY readers DESC;

-- 6. 알림을 허락한 비율과 눌러서 돌아온 수
SELECT
  COUNTIF(event_name = 'notice_answer') AS asked,
  COUNTIF(event_name = 'notice_permission' AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'is_allowed') = 1) AS allowed,
  COUNTIF(event_name = 'notice_open' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'notice') = 'news') AS opened_news,
  COUNTIF(event_name = 'notice_open' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'notice') = 'match') AS opened_match,
  COUNTIF(event_name = 'notice_open' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'notice') = 'fortune') AS opened_fortune
FROM `PROJECT.analytics_ID.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20270115' AND '20270214';

-- 7. 다시 오는 사람: 처음 연 날부터 1, 7, 30일째
WITH days AS (
  SELECT DISTINCT user_pseudo_id, PARSE_DATE('%Y%m%d', event_date) AS day,
    DATE(TIMESTAMP_MICROS(user_first_touch_timestamp), 'Asia/Seoul') AS first_day
  FROM `PROJECT.analytics_ID.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20270115' AND '20270331'
)
SELECT first_day, COUNT(DISTINCT user_pseudo_id) AS people,
  COUNT(DISTINCT IF(DATE_DIFF(day, first_day, DAY) = 1, user_pseudo_id, NULL)) AS day_1,
  COUNT(DISTINCT IF(DATE_DIFF(day, first_day, DAY) = 7, user_pseudo_id, NULL)) AS day_7,
  COUNT(DISTINCT IF(DATE_DIFF(day, first_day, DAY) = 30, user_pseudo_id, NULL)) AS day_30
FROM days GROUP BY first_day ORDER BY first_day;
