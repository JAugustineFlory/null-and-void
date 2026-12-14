class_name PlayableCrew
extends RefCounted
## The twelve crew members players choose between in the lobby, six on each body
## type. The pick sets only their voice and body type; players name themselves.
## Approved by Augustine 2026-10-20 (script/drafts/playable-crew.md, revised 17:04Z).
## Each one's barks and effort sounds are recorded under
## audio/voice/crew_<slug>/; Graphics builds their looks.

const CAST := [
	{"slug": "dana", "name": "Dana Okafor", "age": "30s", "body": 2, "about": "Ex-cable installer"},
	{"slug": "priya", "name": "Priya Raman", "age": "20s", "body": 2, "about": "Ran a phone-repair kiosk at the mall"},
	{"slug": "rosa", "name": "Rosa Delgado", "age": "30s", "body": 2, "about": "A school office manager doing nights for extra cash"},
	{"slug": "kit", "name": "Kit Larsen", "age": "20s", "body": 2, "about": "Bike courier and rooftop free-runner"},
	{"slug": "june", "name": "June Whitaker", "age": "60s", "body": 2, "about": "Ham-radio operator for forty years"},
	{"slug": "mei", "name": "Mei Tanaka", "age": "30s", "body": 2, "about": "Ex-barista with a nervous laugh"},
	{"slug": "marcus", "name": "Marcus Bell", "age": "40s", "body": 1, "about": "Former mall security guard"},
	{"slug": "theo", "name": "Theo Brandt", "age": "20s", "body": 1, "about": "A gamer with a sarcastic streak"},
	{"slug": "sam", "name": "Sam Abara", "age": "30s", "body": 1, "about": "Professional mover"},
	{"slug": "luis", "name": "Luis Ortega", "age": "50s", "body": 1, "about": "Handyman"},
	{"slug": "ike", "name": "Ike Novak", "age": "20s", "body": 1, "about": "A startup dropout who talks in buzzwords"},
	{"slug": "walt", "name": "Walt Henley", "age": "30s", "body": 1, "about": "Power-company lineman between storm callouts"},
]

## Strong enough that two of them can pry a stuck lift's doors apart (E9,
## plan/environment-play.md). Augustine 2026-11-21: five, women among them
## (22:08Z), the fifth June (22:51Z).
const STRONG := ["dana", "sam", "walt", "marcus", "june"]


## Footstep loudness (Augustine 2026-12-14, every floor with a hearing enemy): a
## stealth attribute that scales every noise someone's movement makes (Player
## noise_made: steps, sprints, landings). It goes with weight (CrewBody.pounds),
## from QUIETEST to LOUDEST, a standard body (171 lb) at 1.0, and a background
## can make someone quieter than their weight says. Kit, the free-runner, is the
## quietest of all. The spread stays modest, so no pick is simply best.
const QUIETEST := 0.85
const LOUDEST := 1.2
## How much louder each pound over the standard body (and quieter each pound under).
const LOUD_PER_POUND := 0.0021
const STANDARD_POUNDS := 171
## Lighter on their feet than their weight says: Kit the free-runner, and Marcus,
## ten years of night patrols as a mall guard (about 1.0, below Walt and Luis;
## Augustine 2026-12-14).
const LIGHT_FOOTED := {"kit": 0.1, "marcus": 0.12}


## How loud `slug`'s movement is, weighing `pounds`.
static func footstep_loudness(slug: String, pounds: int) -> float:
	var by_weight := clampf(1.0 + LOUD_PER_POUND * (pounds - STANDARD_POUNDS), QUIETEST, LOUDEST)
	return by_weight - float(LIGHT_FOOTED.get(slug, 0.0))


static func is_strong(slug: String) -> bool:
	return STRONG.has(slug)


static func slugs() -> Array:
	return CAST.map(func(c): return c.slug)


## One crew member's entry, or {} if there's no such slug.
static func info(slug: String) -> Dictionary:
	for c in CAST:
		if c.slug == slug:
			return c
	return {}


## The slugs on body type `body` (1 or 2), in CAST order.
static func on_body(body: int) -> Array:
	return CAST.filter(func(c): return c.body == body).map(func(c): return c.slug)
