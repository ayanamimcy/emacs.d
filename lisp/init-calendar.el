;;; init-calendar.el --- 日历和节假日 -*- lexical-binding: t; -*-

;;; Commentary:
;; M-x calendar 打开日历。节假日要在 agenda 里显示，见 README。
;; 日历里按 p C 查看农历。

;;; Code:

(require 'init-custom)

;; 日历和下面的农历、节假日都等用到时（M-x calendar、agenda）才加载，启动时不加载
(use-package calendar
  :ensure nil
  :defer t
  :custom
  (calendar-week-start-day 1)           ; 周一开始
  (calendar-mark-holidays-flag t))

(when my-chinese-calendar
  (use-package cal-china-x
    :after calendar
    :demand t                           ; calendar 一加载就跟着加载
    :functions cal-china-x-setup
    :config
    (cal-china-x-setup)                 ; 放在 :config 里，放在 :init 会在启动时就加载日历
    (setq cal-china-x-important-holidays cal-china-x-chinese-holidays
          cal-china-x-general-holidays '((holiday-lunar 1 15 "元宵节")
                                         (holiday-lunar 7 7 "七夕节"))
          calendar-holidays (append cal-china-x-important-holidays
                                    cal-china-x-general-holidays))))

(when my-japanese-holidays
  (use-package japanese-holidays
    :after calendar
    :config
    (setq calendar-holidays (append calendar-holidays japanese-holidays))))

(provide 'init-calendar)

;;; init-calendar.el ends here
