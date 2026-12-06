# Swipe word list: bucket "first+last letter" -> space-joined words. Common words get a boost.
# ponytail: /usr/share/dict/words has no frequency; hand list below covers the top words. Swap in a real frequency list when ranking matters.
import json, sys
COMMON = """the be to of and a in that have i it for not on with he as you do at this but his by from they we say her she or an
will my one all would there their what so up out if about who get which go me when make can like time no just him know take people
into year your good some could them see other than then now look only come its over think also back after use two how our work first
well way even new want because any these give day most us is was are were been has had did said got made going am im dont cant its
yes ok okay hi hello thanks thank please sorry love today tomorrow tonight morning night home where why really very much more here
let lets need feel still right sure great nice cool fine maybe call text send meet later soon next week time happy hope miss friend
should something nothing everything anything someone always never again before every each many those such through down off while
being both under same long little big old own last high few place world life hand part child eye woman man thing find tell ask seem
leave put mean keep begin help talk turn start show hear play run move live believe hold bring happen write provide sit stand lose
pay include continue set learn change lead understand watch follow stop create speak read allow add spend grow open walk win offer
remember consider appear buy wait serve die build stay fall cut reach kill remain eat drink sleep food water car phone money job school""".split()
words = set()
for w in open(sys.argv[1]):
    w = w.strip()
    if w.isascii() and w.isalpha() and w.islower() and 2 <= len(w) <= 14: words.add(w)
words |= set(COMMON) | {"a", "i"}
buckets = {}
for w in sorted(words):
    buckets.setdefault(w[0] + w[-1], []).append(w)
out = {k: " ".join(v) for k, v in buckets.items()}
out["_common"] = " ".join(COMMON)
assert "the" in out["te"].split() and "hello" in out["ho"].split()
json.dump(out, open(sys.argv[2], "w"), separators=(",", ":"))
print(len(words), "words")
