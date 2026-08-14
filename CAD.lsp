;;; ============================================================
;;; TurboLSP - CAD.lsp
;;; Practical AutoLISP utilities for everyday AutoCAD work
;;; 
;;; License: MIT
;;; ============================================================

;;; Flatten selected objects to Z = 0
(defun C:FF (/ selection index entity)
  (if (setq selection (ssget "_:L"))
    (progn
      (setq index 0)
      (while (< index (sslength selection))
        (setq entity (ssname selection index))
        (command "_.MOVE" entity "" "0,0,0" "0,0,1e99")
        (command "_.MOVE" entity "" "0,0,0" "0,0,-1e99")
        (setq index (1+ index)))
      (princ (strcat "\nFlattened " (itoa (sslength selection)) " object(s) to Z=0.")))
    (princ "\nNo objects selected."))
  (princ)
)

;;; Change text height of selected TEXT / MTEXT
(defun C:TH (/ selection height index entity data)
  (if (setq selection (ssget '((0 . "*TEXT"))))
    (progn
      (setq height (getreal "\nNew text height: "))
      (if height
        (progn
          (setq index 0)
          (while (< index (sslength selection))
            (setq entity (ssname selection index)
                  data (entget entity))
            (if (assoc 40 data)
              (progn
                (entmod (subst (cons 40 height) (assoc 40 data) data))
                (entupd entity)))
            (setq index (1+ index)))
          (princ (strcat "\nText height updated on " (itoa (sslength selection)) " object(s).")))
        (princ "\nInvalid height.")))
    (princ "\nNo text objects selected."))
  (princ)
)

;;; Zoom to selected objects
(defun C:ZZ (/ selection)
  (if (setq selection (ssget))
    (progn
      (sssetfirst nil selection)
      (command "_.ZOOM" "_O"))
    (princ "\nNo objects selected."))
  (princ)
)

;;; ------------------------------------------------------------
;;; Selection Helpers
;;; ------------------------------------------------------------

;;; Select objects and make them the previous selection
(defun C:S (/ selection)
  (if (setq selection (ssget))
    (progn
      (command "_.SELECT" selection "")
      (princ (strcat "\nSelected objects: " (itoa (sslength selection)) ".")))
    (princ "\nNo objects selected."))
  (princ)
)

;;; Restore and highlight the previous selection
(defun C:SSS (/ selection)
  (if (setq selection (ssget "_P"))
    (sssetfirst nil selection)
    (princ "\nPrevious selection is unavailable."))
  (princ)
)

;;; Start MOVE with the previous selection
(defun C:QQ (/ selection)
  (if (setq selection (ssget "_P"))
    (progn
      (sssetfirst nil selection)
      (command "_.MOVE"))
    (princ "\nPrevious selection is unavailable."))
  (princ)
)

;;; Select similar → Erase
(defun C:EE ()
  (command "_.SELECTSIMILAR")
  (command "_.ERASE")
  (princ)
)

;;; Select similar → Isolate
(defun C:II ()
  (command "_.SELECTSIMILAR")
  (command "_.ISOLATEOBJECTS")
  (princ)
)

;;; Select similar → Move
(defun C:SEAM ()
  (command "_.SELECTSIMILAR")
  (command "_.MOVE")
  (princ)
)

;;; Join selected lines and polylines
(defun C:JL (/ selection)
  (if (setq selection (ssget '((0 . "LINE,LWPOLYLINE,POLYLINE"))))
    (progn
      (sssetfirst nil selection)
      (command "_.JOIN"))
    (princ "\nNo suitable objects selected."))
  (princ)
)

;;; Retain only preselected objects completely inside a window
(defun C:REVERSESELECT (/ *error* olderr original inside kept point-one point-two index entity)
  (setq olderr *error*)
  (defun *error* (message)
    (if original (sssetfirst nil original))
    (setq *error* olderr)
    (if (and message (/= message "Function cancelled") (/= message "quit / exit abort"))
      (princ (strcat "\nError: " message)))
    (princ))
  (setq original (ssget "_I"))
  (if (not original)
    (princ "\nNothing is currently selected. Select objects first, then run REVERSESELECT.")
    (progn
      (setq point-one (getpoint "\nFirst window point: "))
      (if point-one (setq point-two (getcorner point-one "\nOpposite corner: ")))
      (if (and point-one point-two)
        (progn
          (setq inside (ssget "_W" point-one point-two) kept (ssadd))
          (if inside
            (progn
              (setq index 0)
              (while (< index (sslength original))
                (setq entity (ssname original index))
                (if (ssmemb entity inside) (ssadd entity kept))
                (setq index (1+ index)))))
          (sssetfirst nil nil)
          (if (> (sslength kept) 0)
            (progn
              (sssetfirst nil kept)
              (princ (strcat "\nKept " (itoa (sslength kept)) " of "
                             (itoa (sslength original)) " originally selected entities.")))
            (princ "\nNo originally selected entities are completely inside the window.")))
        (progn
          (sssetfirst nil original)
          (princ "\nREVERSESELECT cancelled; original selection restored.")))))
  (setq *error* olderr)
  (princ)
)

;;; Place evenly spaced points along a selected polyline, inset from both ends
(defun C:POINT-LAYOUT (/ selection entity object start-offset total-length inner-length
                       requested-spacing segment-count actual-spacing index point-count
                       point-distance point old-pdmode old-pdsize)
  (vl-load-com)
  (setq old-pdmode (getvar "PDMODE") old-pdsize (getvar "PDSIZE"))
  (setvar "PDMODE" 34)
  (setvar "PDSIZE" 5.0)
  (vl-cmdf "_.REGEN")
  (princ "\nSelect a joined polyline: ")
  (setq selection (entsel))
  (if (not selection)
    (princ "\nNo entity selected.")
    (progn
      (setq entity (car selection) object (vlax-ename->vla-object entity))
      (if (not (member (vla-get-objectname object)
                       '("AcDbPolyline" "AcDb2dPolyline" "AcDb3dPolyline")))
        (princ "\nSelected entity is not a polyline.")
        (progn
          (setq start-offset (getdist "\nOffset at both ends: ")
                requested-spacing (getdist "\nDistance between points: "))
          (if (and start-offset requested-spacing (> start-offset 0.0) (> requested-spacing 0.0))
            (progn
              (setq total-length (vlax-curve-getdistatparam object (vlax-curve-getendparam object))
                    inner-length (- total-length (* 2 start-offset)))
              (if (>= inner-length 0.0)
                (progn
                  (setq segment-count (fix (/ inner-length requested-spacing)))
                  (if (< (* segment-count requested-spacing) inner-length)
                    (setq segment-count (1+ segment-count)))
                  (if (< segment-count 1) (setq segment-count 1))
                  (setq actual-spacing (/ inner-length (float segment-count)) index 0 point-count 0)
                  (while (<= index segment-count)
                    (setq point-distance (+ start-offset (* index actual-spacing))
                          point (vlax-curve-getpointatdist object point-distance))
                    (if point
                      (progn
                        (if (= (type point) 'vlax-safearray)
                          (setq point (vlax-safearray->list point)))
                        (entmake (list (cons 0 "POINT") (cons 10 point)))
                        (setq point-count (1+ point-count))))
                    (setq index (1+ index)))
                  (princ (strcat "\nPlaced " (itoa point-count) " points along the polyline."))
                  (princ (strcat "\nActual spacing used: " (rtos actual-spacing 2 4) " units.")))
                (princ "\nOffset values are too large for this polyline.")))
            (princ "\nOffset and point distance must be positive."))))))
  (setvar "PDMODE" old-pdmode)
  (setvar "PDSIZE" old-pdsize)
  (vl-cmdf "_.REGEN")
  (princ)
)

;;; ------------------------------------------------------------
;;; Layer Tools
;;; ------------------------------------------------------------

;;; Move selection to DEFPOINTS
(defun C:DF (/ selection)
  (if (setq selection (ssget))
    (progn
      (vl-cmdf "_.CHPROP" selection "" "_LA" "DEFPOINTS" "_C" "BYLAYER" "")
      (sssetfirst nil selection))
    (princ "\nNo objects selected."))
  (princ)
)

;;; Set current layer to DEFPOINTS
(defun C:DEF ()
  (command "_.CLAYER" "DEFPOINTS")
  (command "_.CECOLOR" "256")
  (princ)
)

;;; Move selection to non-plot layer
(defun C:NP (/ selection)
  (if (setq selection (ssget))
    (vl-cmdf "_.CHPROP" selection "" "_LA" "!NONPLOT" "_C" "3" "")
    (princ "\nNo objects selected."))
  (princ)
)

;;; Create new non-plotting layer
(defun C:NL (/ layer-name)
  (if (/= (setq layer-name (getstring T "\nEnter new layer name: ")) "")
    (command "_.LAYER" "_Make" layer-name "_Color" "217" ""
             "_Plot" "N" "" "" "" "" "")
    (princ "\nLayer creation canceled."))
  (princ)
)

;;; Freeze layers of selected objects
(defun C:LC (/ selection index entity layer)
  (if (setq selection (ssget))
    (progn
      (setq index 0)
      (while (< index (sslength selection))
        (setq entity (ssname selection index)
              layer (cdr (assoc 8 (entget entity))))
        (if (and layer (not (wcmatch (strcase layer) "0,DEFPOINTS")))
          (command "_.LAYER" "_Freeze" layer ""))
        (setq index (1+ index)))
      (princ "\nSelected layers frozen."))
    (princ "\nNo objects selected."))
  (princ)
)

;;; Thaw all layers
(defun C:LU ()
  (command "_.LAYER" "_Thaw" "*" "")
  (princ "\nAll layers thawed.")
  (princ)
)

;;; Select every object on the layer of a picked object.
(defun C:SA (/ picked entity layer selection)
  (if (and (setq picked (entsel "\nSelect an object to identify its layer: "))
           (setq entity (car picked))
           (setq layer (cdr (assoc 8 (entget entity))))
           (setq selection
                 (ssget "_X"
                        (list (cons 8 layer)
                              (cons 410 (getvar "CTAB"))))))
    (progn
      (sssetfirst nil selection)
      (princ (strcat "\nSelected objects on layer " layer ": "
                     (itoa (sslength selection)) ".")))
    (princ "\nNo objects found on the selected layer."))
  (princ)
)

;;; Copy the layer of a source object to a set of target objects.
(defun C:ML (/ source source-data source-layer targets)
  (if (and (setq source (car (entsel "\nSelect source object: ")))
           (setq source-data (entget source))
           (setq source-layer (cdr (assoc 8 source-data)))
           (progn
             (princ "\nSelect target objects: ")
             (ssget "_:L")))
    (progn
      (vl-cmdf "_.CHPROP" targets "" "_LA" source-layer "")
      (princ (strcat "\nLayer applied to " (itoa (sslength targets))
                     " object(s).")))
    (princ "\nLayer matching canceled."))
  (princ)
)

;;; Isolate the layer of a selected object.
;;; LYI is used so the native LAYISO command remains available unchanged.
(defun C:LYI (/ entity layer)
  (if (and (setq entity (car (entsel "\nSelect object on layer to isolate: ")))
           (setq layer (cdr (assoc 8 (entget entity)))))
    (command "_.LAYISO" entity "")
    (princ "\nLayer isolation canceled."))
  (princ)
)

;;; Restore layers hidden by layer isolation.
(defun C:LYU ()
  (command "_.LAYUNISO")
  (princ "\nLayer isolation removed.")
  (princ)
)

;;; Repeat the next command until canceled.
;;; AutoCAD's MULTIPLE command provides the repeat loop.
(defun C:RP ()
  (command "_.MULTIPLE" pause)
  (princ)
)

;;; Erase all objects on the layer of a selected object after confirmation.
(defun C:EALL (/ picked entity layer selection answer)
  (if (and (setq picked (entsel "\nSelect an object on the layer to erase: "))
           (setq entity (car picked))
           (setq layer (cdr (assoc 8 (entget entity)))))
    (progn
      (initget 1 "Yes No")
      (setq answer (getkword (strcat "\nErase all objects on layer " layer
                                    "? [Yes/No]: ")))
      (if (= answer "Yes")
        (if (setq selection
                  (ssget "_X"
                         (list (cons 8 layer)
                               (cons 410 (getvar "CTAB")))))
          (progn
            (command "_.UNDO" "_Begin")
            (command "_.ERASE" selection "")
            (command "_.UNDO" "_End")
            (princ (strcat "\nErased " (itoa (sslength selection))
                           " object(s) from layer " layer ".")))
          (princ "\nNo objects found on that layer."))
        (princ "\nErase operation canceled.")))
    (princ "\nLayer selection canceled."))
  (princ)
)

;;; Restore World UCS and align the view to the world XY plane.
(defun C:UCSW ()
  (command "_.UCS" "_World")
  (command "_.PLAN" "_World")
  (princ "\nWorld UCS and plan view restored.")
  (princ)
)

;;; ------------------------------------------------------------
;;; Text Tools
;;; ------------------------------------------------------------

;;; Find text by exact content
(defun C:FSC (/ text selection)
  (setq text (getstring T "\nEnter text to find (exact match; * and ? supported): "))
  (if (/= text "")
    (if (setq selection
              (ssget "_X"
                     (list '(0 . "*TEXT")
                           (cons 1 text)
                           (cons 410 (getvar "CTAB")))))
      (progn
        (sssetfirst nil selection)
        (princ (strcat "\nMatches found: " (itoa (sslength selection)) ".")))
      (princ "\nNo matching text was found.")))
  (princ)
)

;;; Copy text content from one object to another
(defun C:DC (/ source source-data source-text destination destination-data text-code)
  (if (and (setq source (car (entsel "\nSelect source text: ")))
           (setq destination (car (entsel "\nSelect destination text: "))))
    (progn
      (setq source-data (entget source)
            destination-data (entget destination)
            source-text (assoc 1 source-data)
            text-code (assoc 1 destination-data))
      (if (and source-text text-code)
        (progn
          (entmod (subst (cons 1 (cdr source-text)) text-code destination-data))
          (entupd destination))
        (princ "\nBoth selections must contain editable text.")))
    (princ "\nText transfer canceled."))
  (princ)
)

;;; Increment trailing number (preserves zero padding)
(defun C:AD (/ entity entity-data text-pair text prefix number-text position
             number width new-text)
  (if (setq entity (car (entsel "\nSelect text to increment: ")))
    (progn
      (setq entity-data (entget entity)
            text-pair (assoc 1 entity-data))
      (if (and text-pair (setq text (cdr text-pair)))
        (progn
          (setq position (strlen text))
          (while (and (> position 0)
                      (wcmatch (substr text position 1) "[0-9]"))
            (setq position (1- position)))
          (if (= position (strlen text))
            (princ "\nSelected text must end with a number.")
            (progn
              (setq prefix (substr text 1 position)
                    number-text (substr text (1+ position))
                    width (strlen number-text)
                    number (itoa (1+ (atoi number-text))))
              (while (< (strlen number) width)
                (setq number (strcat "0" number)))
              (setq new-text (strcat prefix number))
              (entmod (subst (cons 1 new-text) text-pair entity-data))
              (entupd entity))))
        (princ "\nSelected entity does not contain editable text.")))
    (princ "\nText increment canceled."))
  (princ)
)

;;; Update date text to today
(defun C:NOW (/ entity entity-data old-date format date-value year month day
               month-name new-date)
  (princ "\nSelect date text to update.")
  (if (setq entity (car (entsel)))
    (progn
      (setq entity-data (entget entity)
            old-date (cdr (assoc 1 entity-data)))
      (cond
        ((and (= (strlen old-date) 10)
              (wcmatch old-date "####-##-##"))
         (setq format 'iso))
        ((and (= (strlen old-date) 11)
              (wcmatch (strcase (substr old-date 6 3))
                       "JAN,FEB,MAR,APR,MAY,JUN,JUL,AUG,SEP,OCT,NOV,DEC"))
         (setq format 'long))
        (T (princ "\nSupported formats: YYYY-MM-DD or YYYY MMM DD.")))
      (if format
        (progn
          (setq date-value (rtos (getvar "CDATE") 2 0)
                year (substr date-value 1 4)
                month (substr date-value 5 2)
                day (substr date-value 7 2)
                month-name (nth (1- (atoi month))
                                '("JAN" "FEB" "MAR" "APR" "MAY" "JUN"
                                  "JUL" "AUG" "SEP" "OCT" "NOV" "DEC"))
                new-date (if (= format 'iso)
                           (strcat year "-" month "-" day)
                           (strcat year " " month-name " " day)))
          (entmod (subst (cons 1 new-date) (assoc 1 entity-data) entity-data))
          (entupd entity)
          (princ "\nDate updated successfully."))))
    (princ "\nNo date text selected."))
  (princ)
)

;;; Convert TEXT → MTEXT
(defun C:MT (/ selection)
  (if (setq selection (ssget '((0 . "TEXT"))))
    (progn
      (sssetfirst nil selection)
      (command "_.TXT2MTXT"))
    (princ "\nNo TEXT objects selected."))
  (princ)
)

;;; Convert MTEXT → TEXT (explode)
(defun C:TX (/ selection index entity)
  (if (setq selection (ssget '((0 . "MTEXT"))))
    (progn
      (setq index 0)
      (while (< index (sslength selection))
        (setq entity (ssname selection index))
        (vl-catch-all-apply 'vl-cmdf (list "_.EXPLODE" entity ""))
        (setq index (1+ index)))
      (princ (strcat "\nConverted " (itoa (sslength selection)) " MTEXT object(s).")))
    (princ "\nNo MTEXT objects selected."))
  (princ)
)

;;; ------------------------------------------------------------
;;; Block Tools
;;; ------------------------------------------------------------

;;; Quick Block
(defun C:QB (/ selection insertion-point block-number block-name)
  (if (and (setq selection (ssget "_:L"))
           (setq insertion-point (getpoint "\nSpecify insertion point: ")))
    (progn
      (setq block-number 1
            block-name (strcat "MyBlock" (itoa block-number)))
      (while (tblsearch "BLOCK" block-name)
        (setq block-number (1+ block-number)
              block-name (strcat "MyBlock" (itoa block-number))))
      (command "_.-BLOCK" block-name insertion-point selection "")
      (command "_.-INSERT" block-name insertion-point "" "" ""))
    (princ "\nBlock creation canceled."))
  (princ)
)

;;; Make all blocks explodable + burst everything (requires Express Tools)
(defun C:BURSTATTACK (/ document blocks block selection)
  (vl-load-com)
  (setq document (vla-get-ActiveDocument (vlax-get-acad-object))
        blocks (vla-get-Blocks document))
  (vlax-for block blocks
    (if (not (wcmatch (vla-get-Name block) "`**_Space*"))
      (vla-put-Explodable block :vlax-true)))
  (while (setq selection (ssget "_X" '((0 . "INSERT"))))
    (sssetfirst nil selection)
    (C:BURST))
  (princ)
)

;;; Set explodable flag on selected blocks
(defun C:SETEXPLOSIVES (/ selection option names index entity block-name block-record)
  (if (setq selection (ssget '((0 . "INSERT"))))
    (progn
      (initget 1 "Yes No")
      (setq option (if (= (getkword "\nSet explodable [Yes/No]: ") "Yes") 1 0)
            index (sslength selection))
      (while (> index 0)
        (setq index (1- index)
              entity (ssname selection index)
              names (cons (cdr (assoc 2 (entget entity))) names)))
      (foreach block-name (CAD:Unique names)
        (setq block-record (entget (tblobjname "BLOCK" block-name)))
        (if (assoc 280 block-record)
          (entmod (subst (cons 280 option) (assoc 280 block-record) block-record))))))
  (princ)
)

;;; Simple block counter
(defun C:CB (/ selection blocks name count result)
  (if (setq selection (ssget '((0 . "INSERT"))))
    (progn
      (setq blocks '())
      (repeat (setq count (sslength selection))
        (setq name (cdr (assoc 2 (entget (ssname selection (setq count (1- count)))))))
        (setq blocks (cons name blocks)))
      (setq result '())
      (foreach name (CAD:Unique blocks)
        (setq result (cons (cons name (length (vl-remove-if-not '(lambda (x) (= x name)) blocks))) result)))
      (princ "\n--- Block Count ---")
      (foreach item (reverse result)
        (princ (strcat "\n" (car item) " : " (itoa (cdr item)))))
      (princ "\n-------------------"))
    (princ "\nNo blocks selected."))
  (princ)
)

;;; ------------------------------------------------------------
;;; Cleanup Tools
;;; ------------------------------------------------------------

;;; Quick Purge + Regen
(defun C:PP ()
  (command "_.UNDO" "_Begin")
  (command "_.-PURGE" "_A" "*" "_N")
  (command "_.REGENALL")
  (command "_.UNDO" "_End")
  (princ "\nPurge complete.")
  (princ)
)

;;; Audit the drawing and automatically repair detected errors.
(defun C:AUDITFIX ()
  (command "_.UNDO" "_Begin")
  (command "_.AUDIT" "_Yes")
  (command "_.REGENALL")
  (command "_.UNDO" "_End")
  (princ "\nDrawing audit and repair complete.")
  (princ)
)

;;; Explode all MTEXT
(defun C:XALLMTEXT (/ selection count index entity)
  (if (setq selection (ssget "_X" '((0 . "MTEXT"))))
    (progn
      (setq count (sslength selection)
            index 0)
      (while (< index count)
        (setq entity (ssname selection index))
        (vl-catch-all-apply 'vl-cmdf (list "_.EXPLODE" entity ""))
        (setq index (1+ index)))
      (princ (strcat "\nMTEXT objects exploded: " (itoa count) ".")))
    (princ "\nNo MTEXT objects found."))
  (princ)
)

;;; Delete all WIPEOUT
(defun C:XDELWIPEOUT (/ selection count index)
  (if (setq selection (ssget "_X" '((0 . "WIPEOUT"))))
    (progn
      (setq count (sslength selection)
            index 0)
      (while (< index count)
        (entdel (ssname selection index))
        (setq index (1+ index)))
      (princ (strcat "\nWIPEOUT objects deleted: " (itoa count) ".")))
    (princ "\nNo WIPEOUT objects found."))
  (princ)
)

;;; Keep only objects inside a rectangular zone
(defun C:ZONEKEEPER (/ first-point second-point keep-set all-set erase-set
                     index entity layer-name layer-data canceled)
  (princ "\n========== ZONEKEEPER ==========")
  (princ "\nSpecify the rectangular area to retain.")
  (while (and (not keep-set) (not canceled))
    (if (and (setq first-point (getpoint "\nFirst window point: "))
             (setq second-point (getcorner first-point "\nOpposite corner: ")))
      (setq keep-set (ssget "_W" first-point second-point))
      (progn
        (princ "\nZone selection canceled.")
        (setq canceled T)))
    (if (and (not keep-set) first-point)
      (princ "\nNo objects found; try again.")))
  (if keep-set
    (progn
      (setq all-set (ssget "_X")
            erase-set (ssadd)
            index 0)
      (if all-set
        (while (< index (sslength all-set))
          (setq entity (ssname all-set index)
                layer-name (cdr (assoc 8 (entget entity)))
                layer-data (tblsearch "LAYER" layer-name))
          (if (and layer-data
                   (= 0 (logand 7 (cdr (assoc 70 layer-data))))
                   (>= (cdr (assoc 62 layer-data)) 0)
                   (not (ssmemb entity keep-set)))
            (ssadd entity erase-set))
          (setq index (1+ index))))
      (command "_.UNDO" "_Begin")
      (if (> (sslength erase-set) 0)
        (progn
          (command "_.ERASE" erase-set "")
          (princ (strcat "\nObjects deleted outside the zone: "
                         (itoa (sslength erase-set)) ".")))
        (princ "\nNo objects found outside the zone."))
      (command "_.UNDO" "_End")
      (command "_.REGENALL")
      (command "_.ZOOM" "_E")
      (princ "\n========== ZONEKEEPER COMPLETE ==========")))
  (princ)
)

;;; ------------------------------------------------------------
;;; Other Utilities
;;; ------------------------------------------------------------

;;; Toggle pickbox size between 3 and 8
(defun C:CrosshairToggle (/ pickbox)
  (setq pickbox (getvar "PICKBOX"))
  (cond ((= pickbox 3) (setvar "PICKBOX" 8))
        ((= pickbox 8) (setvar "PICKBOX" 3))
        (T (princ "\nPICKBOX must be 3 or 8 for this toggle.")))
  (princ)
)

;;; Insert filename + folder as field text
(defun C:TAGS (/ folder-field file-field first-point second-point third-point
               text-height text-entity)
  (setq file-field "%<\\AcVar Filename \\f \"%tc1%fn1\">%"
        folder-field "%<\\AcVar Filename \\f \"%tc1%fn2\">%")
  (if (and (setq first-point (getpoint "\nSpecify first MTEXT corner: "))
           (setq second-point (getcorner first-point "\nSpecify opposite corner: ")))
    (progn
      (setq third-point (list (car first-point) (cadr second-point) 0.0)
            text-height (max 1.0 (float (* (distance first-point third-point) 0.444))))
      (command "_.CLAYER" "DEFPOINTS")
      (command "_.CECOLOR" "256")
      (command "_.MTEXT" first-point "_Justify" "TL" "_Height" text-height
               "_none" "@" (strcat file-field "\n" folder-field ".DWG") "")
      (if (setq text-entity (entlast))
        (command "_.EXPLODE" text-entity "")))
    (princ "\nField text creation canceled."))
  (princ)
)

;;; ------------------------------------------------------------
;;; Helper Functions
;;; ------------------------------------------------------------

(defun CAD:Unique (items / result item)
  (foreach item items
    (if (not (member item result))
      (setq result (cons item result))))
  (reverse result)
)

(princ "\nTurboLSP loaded successfully.")
(princ)
