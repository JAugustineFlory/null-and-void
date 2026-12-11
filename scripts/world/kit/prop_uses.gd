class_name PropUses
extends RefCounted
## What each prop does when used (PropUse). One row per prop type:
##   "prompt":      what it offers ("" for nothing),
##   "lines":       crew slug -> their reaction; "" -> anyone else who takes it;
##                  "-" -> anyone else who refuses,
##   "refuse":      crew slugs who won't take it,
##   "consume":     taking it uses it up,
##   "sound":       its Sfx kind,
##   "achievement": earned by whoever takes it (Achievements id), or absent.
##
## EMPTY until Augustine approves the props and their lines word for word (Voice
## and story drafts them). Tests bring their own rows.
const TYPES := {}
