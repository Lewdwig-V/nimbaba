-- The second world's rooms, in play order. In these, the player steps every ripple through time.
return {
    require("levels.what_goes_around"),
    require("levels.there_and_back"),
    require("levels.here_we_go_again"),
    require("levels.round_table"),
    require("levels.staring_contest"),
    require("levels.mind_the_gap"),
    require("levels.echo_chamber"),
    require("levels.who_blinked"),
    require("levels.inside_job"),
    require("levels.thin_air"),
    require("levels.odd_couple"),
    require("levels.cold_comfort"),
    require("levels.six_of_one"),
    require("levels.double_booked"),
    require("levels.where_we_came_in"),
    -- Not part of the order. A painting in another room says how each is found.
    secrets = { require("levels.are_we_there_yet"), require("levels.well_you_asked") },
}
