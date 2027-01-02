-- The fourth world's rooms, in play order: bigger than the screen, with pivots that point diagonally, and then all eight ways.
return {
    require("levels.is_anyone_there"),
    require("levels.trouble_downstairs"),
    require("levels.cutting_corners"),
    require("levels.friend_of_a_friend"),
    require("levels.spoilt_for_choice"),
    require("levels.none_of_my_business"),
    require("levels.that_was_fine_before"),
    require("levels.robbing_peter"),
    require("levels.look_away_now"),
    require("levels.pass_it_on"),
    require("levels.crossed_wires"),
    require("levels.round_the_houses"),
    require("levels.can_you_hear_me"),
    require("levels.full_circle"),
    require("levels.the_bigger_picture"),
    -- Not part of the order. A painting as big as another room says how each is found.
    secrets = {
        require("levels.two_steps_back"),
        require("levels.not_that_way_either"),
        require("levels.no_good_deed"),
        require("levels.borrowed_time"),
    },
}
