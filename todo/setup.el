;;; setup.el --- Org todo working tree for this template -*- lexical-binding: t -*-
;;
;; Load from the repository root:
;;
;;   emacs --batch --load todo/setup.el --eval '(todo-help)'
;;
;; Interactive: (load-file "todo/setup.el")

(require 'cl-lib)
(require 'org)
(require 'org-agenda)
(require 'org-element)
(require 'org-id)
(require 'subr-x)

(defconst todo-root
  (file-name-as-directory
   (expand-file-name
    (file-name-directory (or load-file-name buffer-file-name default-directory)))))

(defconst todo-agenda-dir-names '("projects" "life" "calendar" "media"))
(defconst todo-inbox-dir (expand-file-name "inbox" todo-root))
(defconst todo-archive-dir (expand-file-name "archive" todo-root))

(setq org-directory todo-root)
(setq org-id-locations-file (expand-file-name ".org-id-locations" todo-root))
(setq org-id-link-to-org-use-id t)
(setq org-log-done 'time)
(setq org-log-into-drawer t)
(setq org-adapt-indentation nil)
(setq org-auto-align-tags nil)
(setq org-tags-column 0)
(if (file-exists-p org-id-locations-file)
    (org-id-locations-load)
  (setq org-id-locations (make-hash-table :test 'equal)
        org-id-files nil))

(setq org-todo-keywords
      '((sequence "TODO(t)" "NEXT(n)" "WAIT(w)" "|" "DONE(d)" "CANCELLED(c)")))

;; Org tags are [[:alnum:]_@#%]+ — no hyphens. Directories keep hyphens.
;; Sample tags for this template; replace with your own areas.
(setq org-tag-alist
      '(("birdcam" . ?b)
        ("life" . ?l)
        ("media" . ?m)))

(defun todo--org-files-in (dir)
  (when (file-directory-p dir)
    (directory-files-recursively dir "\\.org$")))

(defun todo-agenda-files ()
  "Living item files (not inbox, not archive, not README)."
  (append
   (let ((index (expand-file-name "index.org" todo-root)))
     (when (file-exists-p index) (list index)))
   (cl-mapcan
    (lambda (name)
      (todo--org-files-in (expand-file-name name todo-root)))
    todo-agenda-dir-names)))

(defun todo-refresh-agenda-files ()
  (setq org-agenda-files (todo-agenda-files))
  org-agenda-files)

(todo-refresh-agenda-files)

(defun todo--slug (title)
  (let* ((s (downcase title))
         (s (replace-regexp-in-string "[^a-z0-9]+" "-" s))
         (s (replace-regexp-in-string "^-\\|-$" "" s)))
    (substring s 0 (min 60 (length s)))))

(defun todo--created-stamp ()
  (format-time-string "[%Y-%m-%d %a %H:%M]"))

(defun todo--parse-tags (tags)
  (cond
   ((null tags) nil)
   ((listp tags) tags)
   ((stringp tags)
    (split-string (replace-regexp-in-string ":" " " tags) "[ \t]+" t))
   (t (error "tags must be a string or list"))))

(defun todo--priority-cookie ()
  (let ((p (org-element-property :priority (org-element-at-point))))
    (if p (char-to-string p) "-")))

(defun todo--print-heading ()
  (princ
   (format "%s | %s | %s | :%s: | %s | %s\n"
           (or (org-entry-get nil "ID") "-")
           (or (org-get-todo-state) "-")
           (todo--priority-cookie)
           (mapconcat #'identity (org-get-tags) ":")
           (org-get-heading t t t t)
           (file-relative-name (buffer-file-name) todo-root))))

(defun todo-print (match)
  "Print headings matching MATCH across living agenda files."
  (todo-refresh-agenda-files)
  (dolist (f org-agenda-files)
    (with-current-buffer (find-file-noselect f)
      (org-mode)
      (org-map-entries #'todo--print-heading match 'file))))

(defun todo-inbox ()
  "Print headings in inbox/ (unclassified)."
  (dolist (f (or (todo--org-files-in todo-inbox-dir) '()))
    (with-current-buffer (find-file-noselect f)
      (org-mode)
      (org-map-entries #'todo--print-heading nil 'file))))

(defun todo-agenda ()
  "Print the weekly agenda."
  (todo-refresh-agenda-files)
  (org-batch-agenda "a"))

(defun todo-todos ()
  "Print the global TODO list."
  (todo-refresh-agenda-files)
  (org-batch-agenda "t"))

(defun todo-next ()
  "Print NEXT items (the short list agents should work)."
  (todo-print "TODO=\"NEXT\""))

(defun todo--sitrep-item-line ()
  "Print one plaintext line for the heading at point."
  (let ((state (or (org-get-todo-state) "-"))
        (pri (todo--priority-cookie))
        (tags (org-get-tags))
        (title (org-get-heading t t t t))
        (file (file-relative-name (buffer-file-name) todo-root)))
    (princ (format "- [%s]%s %s%s (%s)\n"
                   state
                   (if (string= pri "-") "" (format " [#%s]" pri))
                   title
                   (if tags
                       (format " :%s:" (mapconcat #'identity tags ":"))
                     "")
                   file))))

(defun todo--sitrep-blocked-line ()
  "Return the body's \"It is blocked on ...\" line, or nil."
  (save-excursion
    (let ((end (save-excursion (org-end-of-subtree t t) (point))))
      (org-end-of-meta-data t)
      (when (re-search-forward "^It is blocked on.*$" end t)
        (match-string-no-properties 0)))))

(defun todo--sitrep-print-match (match &optional priorities)
  "Print one line per heading matching MATCH. Return the count.
PRIORITIES is a list of explicit priority cookies to keep, e.g. (\"A\" \"B\").
An Org PRIORITY match cannot do this: entries without a cookie carry the
default priority, so they would match PRIORITY=\"B\" too."
  (let ((n 0))
    (dolist (f org-agenda-files)
      (with-current-buffer (find-file-noselect f)
        (org-mode)
        (org-map-entries
         (lambda ()
           (when (or (null priorities)
                     (member (todo--priority-cookie) priorities))
             (setq n (1+ n))
             (todo--sitrep-item-line)
             (let ((blocked (todo--sitrep-blocked-line)))
               (when blocked
                 (princ (format "    %s\n" blocked))))))
         match 'file)))
    n))

(defun todo--sitrep-count-match (match)
  "Count headings matching MATCH across living agenda files."
  (let ((n 0))
    (dolist (f org-agenda-files)
      (with-current-buffer (find-file-noselect f)
        (org-mode)
        (org-map-entries (lambda () (setq n (1+ n))) match 'file)))
    n))

(defun todo--inbox-entries ()
  "Names under inbox/, excluding dotfiles. Nil when empty or missing."
  (when (file-directory-p todo-inbox-dir)
    (directory-files todo-inbox-dir nil "^[^.]")))

(defun todo--inbox-first-heading (file)
  "First heading of the Org FILE, or nil."
  (with-current-buffer (find-file-noselect file)
    (org-mode)
    (goto-char (point-min))
    (when (org-next-visible-heading 1)
      (org-get-heading t t t t))))

(defun todo-sitrep ()
  "Print the plaintext session-start situation report (sitrep).
Inbox, NEXT items, WAIT [#B] items, prioritised TODOs, and totals.
Used by the just default recipe."
  (todo-refresh-agenda-files)
  (princ "== Inbox ==\n")
  (let ((entries (todo--inbox-entries)))
    (if (null entries)
        (princ "(empty)\n")
      (dolist (name entries)
        (let ((path (expand-file-name name todo-inbox-dir)))
          (if (and (not (file-directory-p path))
                   (string-suffix-p ".org" name))
              (princ (format "- %s: %s\n"
                             name (or (todo--inbox-first-heading path) "-")))
            (princ (format "- %s\n" name)))))))
  (princ "\n== NEXT ==\n")
  (when (zerop (todo--sitrep-print-match "TODO=\"NEXT\""))
    (princ "(none)\n"))
  (princ "\n== WAIT [#B] ==\n")
  (when (zerop (todo--sitrep-print-match "TODO=\"WAIT\"" '("B")))
    (princ "(none)\n"))
  (princ "\n== TODO [#A]/[#B] (promotion candidates) ==\n")
  (when (zerop (todo--sitrep-print-match "TODO=\"TODO\"" '("A" "B")))
    (princ "(none)\n"))
  (princ (format "\nTotals: %d TODO, %d NEXT, %d WAIT.\n"
                 (todo--sitrep-count-match "TODO=\"TODO\"")
                 (todo--sitrep-count-match "TODO=\"NEXT\"")
                 (todo--sitrep-count-match "TODO=\"WAIT\""))))

(defun todo-with-id (id fn)
  "Call FN at the heading whose :ID: is ID, then save."
  (todo-refresh-agenda-files)
  (let ((files (append org-agenda-files
                       (or (todo--org-files-in todo-inbox-dir) '())))
        found)
    (dolist (f files)
      (with-current-buffer (find-file-noselect f)
        (org-mode)
        (org-map-entries
         (lambda ()
           (setq found t)
           (funcall fn)
           (save-buffer))
         (format "ID=\"%s\"" id)
         'file)))
    (unless found
      (error "No heading with ID %s" id))))

(defun todo-set-todo (id keyword)
  (todo-with-id id (lambda () (org-todo keyword))))

(defun todo-set-priority (id cookie)
  "COOKIE is a character or string A, B, or C."
  (let ((ch (if (stringp cookie) (string-to-char cookie) cookie)))
    (todo-with-id id (lambda () (org-priority ch)))))

(defun todo-schedule (id ts)
  (todo-with-id id (lambda () (org-schedule nil ts))))

(defun todo-deadline (id ts)
  (todo-with-id id (lambda () (org-deadline nil ts))))

(defun todo-note (id text)
  "Append TEXT to the heading's :NOTES: drawer."
  (todo-with-id
   id
   (lambda ()
     (save-excursion
       (org-end-of-meta-data t)
       (let ((end (save-excursion (org-end-of-subtree t t) (point))))
         (if (re-search-forward "^[ \t]*:NOTES:" end t)
             (progn
               (goto-char (match-beginning 0))
               (forward-line 1)
               (while (and (not (looking-at-p "^[ \t]*:END:"))
                           (not (eobp)))
                 (forward-line 1))
               (insert (format-time-string "- [%Y-%m-%d %a] ")
                       text "\n"))
           (insert ":NOTES:\n"
                   (format-time-string "- [%Y-%m-%d %a] ")
                   text "\n"
                   ":END:\n")))))))

(defun todo--write-heading (keyword title tags body)
  (insert (if (and keyword (not (string-empty-p keyword)))
              (format "* %s %s\n" keyword title)
            (format "* %s\n" title)))
  (org-mode)
  (goto-char (point-min))
  (let ((id (downcase (org-id-get-create))))
    (org-entry-put nil "ID" id))
  (org-set-property "CREATED" (todo--created-stamp))
  (when-let* ((tag-list (todo--parse-tags tags)))
    (org-set-tags-to tag-list))
  (when (and body (not (string-empty-p body)))
    (org-end-of-meta-data t)
    (insert body (if (string-suffix-p "\n" body) "" "\n")))
  (org-id-get))

(defun todo-new-item (rel-dir title &optional keyword tags body)
  "Create a file-per-item task under REL-DIR (relative to todo/).

KEYWORD defaults to TODO. TAGS is a space- or colon-separated string.
Prints ID, FILE, TITLE."
  (let* ((keyword (or keyword "TODO"))
         (dir (expand-file-name rel-dir todo-root))
         (slug (todo--slug title)))
    (make-directory dir t)
    (let ((tmp (expand-file-name (concat slug ".org") dir)))
      (when (file-exists-p tmp)
        (error "Refusing to overwrite %s" tmp))
      (with-current-buffer (find-file-noselect tmp)
        (let* ((id (todo--write-heading keyword title tags body))
               (final (expand-file-name (format "%s--%s.org" (downcase id) slug) dir)))
          (save-buffer)
          (unless (string= (file-truename (buffer-file-name))
                           (file-truename final))
            (rename-file (buffer-file-name) final t)
            (set-visited-file-name final t t)
            (save-buffer))
          (todo-refresh-agenda-files)
          (princ (format "ID: %s\nFILE: %s\nTITLE: %s\n" id (buffer-file-name) title))
          id)))))

(defun todo-capture (title &optional body)
  "Write an unclassified inbox file. No TODO keyword."
  (make-directory todo-inbox-dir t)
  (let* ((slug (todo--slug title))
         (stamp (format-time-string "%Y%m%dT%H%M%S"))
         (path (expand-file-name (format "%s--%s.org" stamp slug) todo-inbox-dir)))
    (when (file-exists-p path)
      (error "Refusing to overwrite %s" path))
    (with-current-buffer (find-file-noselect path)
      (let ((id (todo--write-heading nil title nil body)))
        (save-buffer)
        (princ (format "ID: %s\nFILE: %s\nTITLE: %s\n" id (buffer-file-name) title))
        id))))

(defun todo-lint ()
  "Check unique IDs and that project/life item files start with a TODO keyword."
  (todo-refresh-agenda-files)
  (let ((seen (make-hash-table :test 'equal))
        (errors 0))
    (dolist (f (append org-agenda-files
                       (or (todo--org-files-in todo-inbox-dir) '())))
      (with-current-buffer (find-file-noselect f)
        (org-mode)
        (org-map-entries
         (lambda ()
           (let ((id (org-entry-get nil "ID")))
             (when id
               (when (gethash id seen)
                 (princ (format "duplicate ID %s in %s (also %s)\n"
                                id f (gethash id seen)))
                 (setq errors (1+ errors)))
               (puthash id f seen))))
         nil 'file))
      (let ((base (file-name-nondirectory f))
            (rel (file-relative-name f todo-root)))
        (when (and (or (string-prefix-p "projects/" rel)
                       (string-prefix-p "life/" rel))
                   (not (string= base "overview.org")))
          (with-current-buffer (find-file-noselect f)
            (org-mode)
            (goto-char (point-min))
            (org-next-visible-heading 1)
            (unless (org-get-todo-state)
              (princ (format "missing TODO keyword on first heading: %s\n" f))
              (setq errors (1+ errors)))))))
    (if (zerop errors)
        (princ "todo-lint: ok\n")
      (princ (format "todo-lint: %d error(s)\n" errors))
      (when noninteractive (kill-emacs 1)))
    errors))

(defun todo-help ()
  (princ "\
Commands (emacs --batch --load todo/setup.el --eval '(...)'):

  (todo-help)
  (todo-inbox)
  (todo-next)
  (todo-sitrep)
  (todo-print MATCH)          ; nil=all; e.g. \"+smart_keymap\"  TODO=\"TODO\"
  (todo-todos)
  (todo-agenda)
  (todo-new-item REL-DIR TITLE &optional KEYWORD TAGS BODY)
  (todo-capture TITLE &optional BODY)
  (todo-set-todo ID KEYWORD)
  (todo-set-priority ID \"A\")
  (todo-schedule ID \"<2026-09-15 Mon>\")
  (todo-deadline ID \"<2026-09-15 Mon>\")
  (todo-note ID \"text\")
  (todo-lint)

Living agenda files: projects/, life/, calendar/, media/, index.org
Omitted: inbox/, archive/, README.org

See todo/README.org and org-todo-management/.
"))

(provide 'todo-setup)
