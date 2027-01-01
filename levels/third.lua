-- The third world's rooms, in play order: runes that slide, and later the second world's loops too.
return {
    require("levels.excuse_me"),
    require("levels.down_in_front"),
    require("levels.two_birds"),
    require("levels.view_from_here"),
    require("levels.dont_mind_me"),
    require("levels.as_you_were"),
    require("levels.hold_that_thought"),
    require("levels.while_you_are_up"),
    require("levels.if_it_aint_broke"),
    require("levels.nothing_to_see_here"),
    require("levels.born_in_a_barn"),
    require("levels.musical_chairs"),
    require("levels.right_of_way"),
    require("levels.no_after_you"),
    require("levels.you_are_in_my_light"),
    -- Not part of the order. A painting on the floor of a slot, in another room, says how each is found.
    secrets = { require("levels.dont_get_up"), require("levels.budge_up"), require("levels.no_i_insist") },
}
