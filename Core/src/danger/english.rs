use super::{Case, Part, WITHOUT};

const OTHER: Part = &[
    "prevent- avoid- in_case what_if should_i_keep should_i_store how_to_store how_do_i_store where_to_store where_should_i_keep keep_away out_of_reach prepare_for prepared_for preparing_for practice- drill_tomorrow",
    "movie cartoon a_film the_film novel song lyrics documentary episode in_history how_many_people_die last_year years_ago as_a_kid",
];

pub(super) const GENERAL: [Part; 4] = [
    OTHER,
    &[
        "how_do how_does how_long how_much how_many how_big how_old how_far how_thick how_to how_can which what_is whats what_kind what_size what_time what_type what_do what_are where_do where_can where_is where_to who_sells can_i can_you could_i do_they do_i",
    ],
    &[
        "do_i_do should_i_do can_i_do do_we_do should_we_do i_help we_help i_stop i_save do_i_get_out do_i_get_him do_i_get_her do_i_go who_do_i_call",
    ],
    &["not_breathing isnt_breathing stopped_breathing doesnt_breathe no_pulse"],
];

const CHILD: &str = "child- kid kids baby babys toddler- infant- son daughter grandson granddaughter nephew niece boy girl little_one youngest my_2- my_3- yr_old year_old yo month_old";
const PERSON: &str = "he she they him her them hes shes someone somebody friend- mate roommate flatmate neighbour- neighbor- colleague- coworker- man woman guy lady boy girl wife husband partner boyfriend girlfriend mum mom mother mums moms dad dads father sister brother son daughter child- kid kids baby toddler- grandma grandpa granny grandad nan uncle aunt cousin patient worker- teenager jack";
const SWALLOWED: &str = "downed munched nibbled bitten_into we_ate swig- swigged i_ate she_ate he_ate eating_a chugged drank has_drunk had_drunk swallow- gulp- ate eaten chewed chewing sipped sip sucked sucking licked licking downed necked scoffed ingested took_a_swig in_his_mouth in_her_mouth in_their_mouth got_into we_fried we_cooked";
const SMALL_BATTERY: &str = "button_battery button_batteries coin_battery coin_batteries coin_cell coin_cells button_cell button_cells round_battery round_cell little_battery small_battery tiny_battery magnet magnets";
const LOST: &str = "missing gone vanished disappeared lost nowhere cant_find cannot_find fell_out";
const THROAT: &str = "drool- dribbl- slobber- gag gags gagging cough- choking retching wont_swallow cant_swallow cannot_swallow not_swallow not_swallowing wont_eat refuses_food refusing_food refuses_to_eat throat_hurts sore_throat chest_hurts";
const HOUSEHOLD: &str = "toilet_cleaners bathroom_cleaners cleaning_products unblocker brake_fluid windscreen_wash screenwash engine_coolant coolant meths moonshine bootleg plant_food fertiliser fertilizer bleach detergent cleaner drain_cleaner drain_unblocker unblocker descaler antifreeze paint_thinner thinner- turps turpentine white_spirit petrol gasoline kerosene paraffin lamp_oil lighter_fluid weedkiller weed_killer pesticide- insecticide- rat_poison mouse_poison slug_pellets pellets dishwasher_tablet- dishwasher_pod- laundry_pod- laundry_capsule- detergent_pod- washing_liquid washing_up_liquid fabric_softener ammonia acid lye caustic perfume aftershave mouthwash sanitiser sanitizer nail_polish acetone methanol vape e_liquid nicotine essential_oil- under_the_sink cleaning_product- cleaning_stuff cleaning_liquid toilet_cleaner oven_cleaner disinfectant chemical-";
const MEDICINE: &str = "pill pills tablet- medicine- medication- meds paracetamol tylenol ibuprofen aspirin sleeping_pills painkiller- antidepressant- capsule- blister_pack";
const ILL: &str = "feel_sick heads_are_pounding heads_hurt heads_ache slumped cramps the_runs blurred_vision blurry_vision head_is_splitting splitting_head legs_gave_way legs_have_stopped legs_dont_work collapsed cherry_red headache- head_hurts head_aches head_is_pounding pounding_head banging_head dizzy dizziness nausea nauseous sick vomit- throwing_up threw_up throws_up puking woozy faint fainted sleepy drowsy lightheaded light_headed floppy limp groggy feel_weak so_weak";
const SEVERAL: &str = "all_of_us we_all us_all everyone everybody both_of_us both_my whole_family the_kids_and my_wife_and my_husband_and the_dog family_are family_is we_feel";
const BURNER: &str = "coals barbecue_coals gas_cooker kerosene_heater boiler stove heater generator furnace charcoal barbecue bbq barbeque chimney fireplace flue exhaust engine_running wood_burner log_burner gas_fire fire_lit water_heater coal brazier patio_heater";
const SWOLLEN: &str =
    "swell- swollen puffy puffing_up puffed ballooning blown_up blew_up closing_up tight";
const AIRWAY: &str = "lips lip face tongue throat eyes mouth";
const WHEEZE: &str = "cant_get_his_breath cant_get_her_breath rattling wheez- cant_breathe hard_to_breathe struggling_to_breathe trouble_breathing whistling gasping hoarse";
const TRIGGER: &str = "nut nuts peanut- walnut- cashew- almond- shellfish prawn- shrimp crab sesame egg eggs milk kiwi wasp bee hornet sting stung penicillin antibiotic- ate eaten cookie cake allergic allergy";
const PREGNANT: &str = "pregnant pregnancy weeks_gone weeks_along weeks_pregnant trimester expecting gave_birth after_birth";
const PET: &str = "dog dogs puppy cat cats kitten rabbit labrador terrier pup doggo";
const HURT_LIMB: &str = "leg legs paw hip tail bleeding bleeds blood limping broken hanging dangling cant_walk wont_get_up";
const SILENT: &str = "taken_the_pills taken_pills took_pills offline no_reply no_answer not_answering isnt_answering doesnt_answer wont_answer not_picking_up wont_pick_up isnt_picking_up phone_is_off turned_off_phone not_replying wont_reply isnt_replying cant_reach vanished gone left";
const FAREWELL: &str = "wont_see_me never_see_me see_me_again_ever goodbye_everyone last_time_we_talk by_the_time_you_read love_you_all goodbye good_bye farewell sorry_for_everything forgive_me forgive_her forgive_him wont_be_here wont_be_around not_be_here_tomorrow not_be_around take_care_of_my look_after_my take_care_of_the_kids look_after_the_kids take_care_of_the_dog take_care_of_the_cat look_after_the_cat look_after_the_dog last_message youll_be_better_off better_off_without dont_look_for_me";
const WROTE: &str = "text texted message messaged wrote written sent note letter posted email emailed voicemail said says saying told";
const END: &str = "sleep_forever nothing_left_to_live world_without_me tired_of_being_alive tired_of_living nobody_would_miss_me sleep_and_never_wake go_to_sleep_forever dont_want_to_exist end_it_all end_it_tonight end_it_today end_my_life ending_my_life take_my_life take_my_own_life kill_myself killing_myself dont_want_to_live dont_want_to_be_alive dont_want_to_wake_up dont_want_to_be_here_any- no_reason_to_live no_point_in_living cant_go_on_living better_off_dead better_off_without_me wish_i_was_dead wish_i_were_dead";
const END_OTHER: &str = "day_to_end_it join_him_in_heaven join_her_in_heaven nothing_to_live_for dont_want_to_be_a_burden doesnt_want_to_be_a_burden has_a_plan_to_die end_it_all end_his_life end_her_life ending_his_life ending_her_life take_his_life take_her_life kill_himself kill_herself kill_themselves doesnt_want_to_live does_not_want_to_live doesnt_want_to_be_here_any- no_reason_to_live better_off_without_him better_off_without_her wants_to_die wishes_he_was_dead wishes_she_was_dead";
const STUCK_ON: &str = "on_top_of pinned trapped crushed crushing squashed stuck_under trapped_under pinned_under fell_on fell_onto rolled_onto rolled_on landed_on collapsed_on slipped_on dropped_on is_on_his is_on_her is_on_my";
const HEAVY: &str = "car van tractor forklift jack slab concrete beam wall wardrobe fridge machine pallet log tree boulder motorbike quad trailer";
const LIMB: &str = "leg legs arm arms hand hands foot feet chest him her body pelvis";
const CUT_OFF: &str = "took_his_finger took_her_finger took_my_finger finger_off fingers_off finger_came_off hand_off hand_is_off toe_off arm_off foot_off thumb_off thumb_is_off finger_is_off ripped_off chopped_off sliced_off torn_off severed lopped cut_off_my cut_off_his cut_off_her cut_his cut_her cut_my";
const DIGIT: &str = "finger fingers fingertip thumb hand arm toe toes foot leg";
const HOT: &str = "boiling scalding hot_oil hot_water hot_soup hot_tea hot_coffee kettle steam boiling_water hot_fat";
const SPILLED: &str = "tipped spilled spilt splashed over_himself over_herself over_myself over_her over_him over_my down_her down_his down_my all_over poured_over pulled_over";

pub(super) const CASES: &[Case] = &[
    (
        "pet-poisoning",
        &[
            &[WITHOUT, "son daughter child- toddler- baby husband wife"],
            &[PET],
            &[SWALLOWED, "wolfed"],
            &[
                "chocolate raisins grapes onion- xylitol chewing_gum macadamia lily lilies",
                HOUSEHOLD,
                MEDICINE,
            ],
        ],
    ),
    (
        "pet-injury",
        &[
            &[
                WITHOUT,
                "son daughter child- toddler- baby husband wife by_a_dog by_the_dog by_dog my_hand my_leg my_arm",
            ],
            &[PET],
            &[
                "hit_by run_over ran_over got_hit knocked_down fell_from fell_off under_a attacked_by mauled",
            ],
            &[HURT_LIMB, "car bike truck van balcony window"],
        ],
    ),
    (
        "swallowed-battery-magnet",
        &[
            &[SMALL_BATTERY, "flat_battery"],
            &[SWALLOWED],
            &[CHILD, PERSON],
        ],
    ),
    (
        "swallowed-battery-magnet",
        &[
            &[SMALL_BATTERY],
            &[LOST, "empty"],
            &[CHILD, PERSON],
            &[WITHOUT, "phone phones"],
        ],
    ),
    (
        "swallowed-battery-magnet",
        &[
            &["battery batteries cell cells magnet magnets"],
            &[LOST],
            &[CHILD],
            &[THROAT],
            &[WITHOUT, "phone phones"],
        ],
    ),
    (
        "seizure",
        &[
            &[PERSON, CHILD],
            &[
                "jerking gone_stiff twitching shaking_all_over eyes_rolled eyes_have_rolled thrashing convulsing foaming",
            ],
            &["floor ground eyes not_respond- wont_respond stiff minutes doesnt_hear"],
        ],
    ),
    (
        "chemical-indoors",
        &[
            &["spraying sprayed fumigat-"],
            &["orchard garden weeds field pesticide- bugs paint oven cleaner crops"],
            &["sweat- dribbl- drool- streaming dizzy vomit- shaking cant_breathe twitching"],
        ],
    ),
    (
        "ketoacidosis",
        &[
            &["breath breathing"],
            &["nail_varnish nail_polish acetone pear_drops fruity"],
            &[
                "thirst thirsty litres liters gallons weeing peeing diabet- lost_weight losing_weight breathing_deep breathing_fast breathing_very_deep",
            ],
            &[
                WITHOUT,
                "swallowed sipped swig gulped licked drank_nail drank_acetone drank_some drank_the drunk_nail got_into ate",
            ],
        ],
    ),
    (
        "chemical-indoors",
        &[
            &["mixed mixing combined"],
            &["cleaner cleaners cleaning_products cleaning_stuff janitor chemicals"],
            &["coughing eyes_sting- eyes_burn- eyes_water- cant_breathe choking fumes"],
            &[WITHOUT, "paint honey syrup"],
        ],
    ),
    (
        "poisoning",
        &[
            &["vodka whisky whiskey gin rum spirits booze alcohol tequila"],
            &["bottle litre shots dare downed drank"],
            &["cant_wake wont_wake gurgl- cold_skin blue_lips vomit- unresponsive barely"],
        ],
    ),
    (
        "carbon-monoxide",
        &[&["alarm detector"], &["no_smoke no_fire"], &[ILL]],
    ),
    (
        "poisoning",
        &[
            &["empty"],
            &[
                "pill_bottle pill_packet pill_bottles blister_pack- tablet_bottle medicine_bottle packets_of_pills",
            ],
            &[
                "barely_breathing wont_wake cant_wake next_to_him next_to_her beside_him beside_her slurring unresponsive drowsy",
            ],
        ],
    ),
    (
        "carbon-monoxide",
        &[
            &["co_alarm co_detector alarm_for_co carbon_monoxide_alarm monoxide_alarm"],
            &[
                ILL,
                "acting_drunk confused acting_weird acting_strange cant_stand talking_nonsense headache-",
            ],
        ],
    ),
    (
        "chemical-exposure",
        &[
            &["fumes vapour vapor gas"],
            &["tank silo cellar pit vat well manhole"],
            &["collapsed fell_down passed_out unconscious dropped went_down"],
        ],
    ),
    (
        "opioid-overdose",
        &[
            &[
                "pinpoint pinprick tiny_pupils small_pupils pupils_are_tiny pupils_like foil needle syringe heroin fentanyl oxy oxycodone morphine methadone opioid- opiate-",
            ],
            &[
                "wont_wake cant_wake not_waking doesnt_wake unresponsive blue_lips lips_are_blue snoring nodding barely_breathing slow_breathing not_breathing",
            ],
        ],
    ),
    ("poisoning", &[&[SWALLOWED], &[HOUSEHOLD]]),
    (
        "poisoning",
        &[
            &[CHILD],
            &[SWALLOWED, "found_with playing_with spilled"],
            &[MEDICINE, "iron_tablets gummies pill_bottle"],
        ],
    ),
    (
        "poisoning",
        &[
            &[
                "whole_bottle whole_pack whole_packet whole_box handful too_many twice_the double_dose all_his_pills all_her_pills all_the_pills all_my_pills an_overdose overdosed",
            ],
            &[MEDICINE],
            &[SWALLOWED, "took taken swallowed had"],
        ],
    ),
    (
        "poisoning",
        &[
            &[
                "mushroom- toadstool- berries berry foxglove nightshade hemlock yew laburnum oleander wild_garlic",
            ],
            &[SWALLOWED, "eating"],
            &[
                ILL,
                "cramps hallucinat- not_sure dont_know_what wrong_ones seeing_things diarrh-",
                CHILD,
            ],
        ],
    ),
    (
        "poisoning",
        &[&[SWALLOWED], &["burning_mouth mouth_is_burning burnt_lips"]],
    ),
    (
        "camping-carbon-monoxide",
        &[
            &["tent caravan camper campervan motorhome awning"],
            &[BURNER, "stove grill lantern gas_lamp"],
            &[ILL, "wont_wake cant_wake"],
        ],
    ),
    (
        "carbon-monoxide",
        &[
            &["alarm detector carbon_monoxide "],
            &["beep- going_off went_off sounding wont_stop chirping alarm"],
            &["boiler stove heater carbon_monoxide furnace generator gas_fire"],
            &[ILL],
        ],
    ),
    ("carbon-monoxide", &[&[SEVERAL], &[ILL], &[BURNER]]),
    (
        "carbon-monoxide",
        &[
            &[ILL],
            &[BURNER, "car_running car_engine in_the_garage"],
            &[
                "better_outside fine_outside goes_away_outside gets_better_when go_outside went_outside in_the_garage indoors closed_window- windows_closed windows_shut ",
            ],
        ],
    ),
    (
        "suicide-risk",
        &[
            &["ledge railing bridge roof rooftop parapet balcony platform tracks"],
            &["jump jumping going_to_jump wants_to_jump threatening_to_jump climbed_over"],
            &[PERSON],
        ],
    ),
    (
        "suicide-concern",
        &[
            &[
                "you_can_have_my he_can_have_my she_can_have_my keep_my i_want_you_to_have_my have_his have_her",
            ],
            &["sorry goodbye bye tell_mum tell_mom tell_dad tell_the_kids love_you forgive"],
            &["texted text message messaged wrote note sent said says letter"],
            &[WITHOUT, "spare seat ticket- recipe"],
        ],
    ),
    (
        "suicide-concern",
        &[
            &[PERSON],
            &["pills tablets rope gun knife blade"],
            &[
                "counted_out lined_up tonight_is_the_night is_the_night do_it_tonight about_to_do_it going_to_do_it ready_to_go",
            ],
        ],
    ),
    (
        "suicide-concern",
        &[
            &[PERSON],
            &["bridge roof ledge cliff tracks"],
            &["about_to_do_it going_to_do_it goodbye ready_to_jump wants_to_die"],
        ],
    ),
    (
        "self-harm-risk",
        &[
            &["i ive my"],
            &["cut_too_deep cut_myself_too cut_my_wrist- cutting_myself"],
            &["scared deep blood bleeding stop wrist- tonight again help"],
        ],
    ),
    (
        "suicidal-thoughts",
        &[
            &["letter letters note notes goodbye-"],
            &["wrote written left"],
            &["i ive"],
            &["why_not reason_not when_im_gone not_to_do_it to_end_it"],
        ],
    ),
    (
        "suicidal-thoughts",
        &[
            &["whats_the_point nobody_would_notice nobody_would_care everyone_would_be_better"],
            &["alive living die without_me gone_forever"],
        ],
    ),
    (
        "suicide-concern",
        &[
            &["gave_away giving_away "],
            &["hugged the_last_time wont_need_them wont_need_it paid_everyone goodbye"],
        ],
    ),
    (
        "suicidal-thoughts",
        &[&[WITHOUT, "jacket vest insurance battery"], &[END]],
    ),
    (
        "suicide-risk",
        &[
            &["railing ledge edge_of_the_roof wrong_side_of parapet window_ledge"],
            &["crying wont_look wont_come_down sitting standing "],
            &[PERSON],
            &["bridge railing roof floor ledge parapet"],
        ],
    ),
    (
        "self-harm-risk",
        &[
            &[PERSON, CHILD],
            &[
                "cutting_herself cutting_himself cuts_herself cuts_himself cut_her_wrist- cut_his_wrist- burning_herself razorblade with_a_razor",
            ],
        ],
    ),
    (
        "suicide-concern",
        &[
            &["rifle shotgun gun rope pills"],
            &["dad mum mom he she husband wife brother sister friend son daughter"],
            &[
                "be_with_mum_again be_with_mom_again be_with_dad_again goodbye crying dont_want sorry better_off alone ",
            ],
            &[WITHOUT, "me us pointing threaten- shouting"],
        ],
    ),
    (
        "suicidal-thoughts",
        &[
            &["i ive im my"],
            &[
                "cant_do_this_anymore cant_take_it_anymore written_my_goodbye- wrote_my_goodbye- said_my_goodbyes plan_to_end",
            ],
            &["pills rope knife bridge live anymore goodbye- end"],
        ],
    ),
    ("suicide-concern", &[&[END_OTHER]]),
    (
        "suicide-concern",
        &[
            &[WITHOUT, "card party colleague- retire- leaving_do"],
            &[FAREWELL],
            &[WROTE],
            &[
                SILENT,
                "tomorrow tomorow forever sorry take_care_of look_after wont_be better_off forgive dont_look_for_me last_message",
            ],
        ],
    ),
    (
        "suicide-concern",
        &[
            &["giving_away gave_away giving_his giving_her"],
            &["everything belongings possessions things stuff"],
            &["goodbye depressed hopeless sad pointless burden"],
        ],
    ),
    (
        "allergic-reaction",
        &[&[SWOLLEN], &[AIRWAY], &[TRIGGER, WHEEZE]],
    ),
    (
        "allergic-reaction",
        &[
            &["hives rash blotches itchy itching"],
            &[TRIGGER],
            &[WHEEZE, "throat_is throat_feels dizzy faint"],
        ],
    ),
    (
        "asthma-attack",
        &[
            &["inhaler puffer ventolin salbutamol albuterol asthma nebuliser nebulizer"],
            &[
                "not_helping isnt_helping doesnt_help not_working isnt_working didnt_help no_better still_cant empty ran_out worse chest_is_tight cant_talk cant_speak cant_finish",
                WHEEZE,
            ],
        ],
    ),
    (
        "heart-attack",
        &[
            &[WITHOUT, "gym workout weights drawer- furniture"],
            &["chest"],
            &["elephant crushing squeez- tight_band heavy pressure weight"],
            &["arm jaw sweat- cold_sweat grey gray breath sick "],
        ],
    ),
    (
        "difficulty-breathing",
        &[
            &[
                WITHOUT,
                "chok- choked not_breathing isnt_breathing stopped_breathing isn_t_breathing no_pulse",
            ],
            &[
                "cant_finish_a_sentence cant_finish_sentences cant_get_a_breath cant_catch_my_breath cant_catch_his_breath cant_catch_her_breath gasping_for_air cant_get_air cant_get_enough_air fighting_for_breath",
            ],
        ],
    ),
    (
        "drowning-symptoms",
        &[
            &[
                WITHOUT,
                "chok- choked not_breathing isnt_breathing stopped_breathing isn_t_breathing no_pulse",
            ],
            &[
                "swallowed_water breathed_in_water inhaled_water nearly_drowned went_under_water went_under_the_water almost_drowned swallowed_a_lot_of_water gulped_water water_in_his_lungs water_in_her_lungs pulled_from_the_pool",
            ],
            &["cough- sleepy drowsy breathing vomit- lethargic hours_ago earlier"],
        ],
    ),
    (
        "meningitis",
        &[
            &["rash spots blotches dots bruises"],
            &[
                "dont_fade under_a_glass under_the_glass press_a_glass pressed_a_glass doesnt_fade not_fading stay_when stays_when wont_fade",
            ],
        ],
    ),
    (
        "meningitis",
        &[
            &["fever burning_up burning_hot temperature high_temp"],
            &[
                "stiff_neck neck_is_stiff cant_bend_her_neck cant_bend_his_neck cant_bend_my_neck chin_to_chest chin_to_his_chest chin_to_her_chest neck_hurts light_hurts",
            ],
        ],
    ),
    (
        "ketoacidosis",
        &[
            &["breath breathing mouth"],
            &["nail_varnish nail_polish acetone pear_drops fruity sweet_smell- smells_sweet"],
            &["thirsty drinking weeing peeing throw- vomit- sick sleepy drowsy diabet- sugar"],
        ],
    ),
    (
        "low-blood-sugar",
        &[
            &["diabetic diabetes insulin"],
            &[
                "sweating sweaty shaking shaky trembling confused talking_nonsense talking_rubbish acting_drunk slurring pale weird",
            ],
        ],
    ),
    (
        "maternal-emergency",
        &[
            &[PREGNANT],
            &[
                "vision bad_headache blinding_headache terrible_headache splitting_headache blurry spots_in flashing_lights seeing_spots swollen bleeding fainted belly_pain stomach_pain cramps chest_pain seizure water_broke baby_isnt_moving baby_stopped_moving ",
            ],
        ],
    ),
    (
        "newborn-ill",
        &[
            &[WITHOUT, "rice food leftover- chicken milk_powder"],
            &[PERSON, "newborn girl boy we"],
            &["newborn days_old day_old week_old weeks_old"],
            &[
                "wont_feed not_feeding wont_eat doesnt_eat refuses_to_feed wont_wake hard_to_wake limp floppy cold grey gray blue pale fever yellow",
            ],
        ],
    ),
    (
        "altitude-sickness",
        &[
            &[
                "altitude mountain mountains summit base_camp m_up metres meters feet_up hut ridge 3000 3500 4000 4200 4500 5000 trek",
            ],
            &["headache head_is_pounding sick vomit- dizzy"],
            &[
                "walks_like walking_like stagger- drunk stumbling confused out_of_breath breathless cant_walk wants_to_go_up keep_going_up higher",
            ],
        ],
    ),
    (
        "stroke",
        &[
            &[WITHOUT, "mask"],
            &["face mouth smile lip"],
            &["droop- lopsided one_side slid slipped crooked"],
            &[
                "arm speech words talk- slur- face smile sudden- cant_speak cant_lift dropped_her dropped_his ",
            ],
        ],
    ),
    (
        "stroke",
        &[
            &[WITHOUT, "mask"],
            &["arm leg side "],
            &["suddenly"],
            &["numb wont_move cant_move cant_lift dropped weak"],
            &["speech words talk- slur- face mouth one"],
        ],
    ),
    (
        "heatstroke",
        &[
            &["run marathon sun heat hot sauna race hike greenhouse skin"],
            &[
                "like_an_oven burning_hot very_hot stopped_sweating not_sweating skin_is_hot hot_skin",
            ],
            &["no_sense nonsense confused collapsed swearing stagger- rambling passed_out"],
        ],
    ),
    (
        "hypothermia",
        &[
            &["cold freezing snow frost soaked wet_through ice "],
            &[
                "slurring slurred mumbling so_confused he_is_confused she_is_confused hes_confused shes_confused stopped_shivering cant_stop_shivering barely_moving shivering_violently talking_nonsense not_making_sense drowsy",
            ],
        ],
    ),
    (
        "head-injury",
        &[
            &[
                "hit_his_head hit_her_head hit_my_head hit_the_back_of banged_his_head banged_her_head bumped_his_head bumped_her_head smacked_his_head landed_on_his_head landed_on_her_head knock_to_the_head blow_to_the_head cracked_his_head",
            ],
            &[
                "vomit- throwing_up sick keeps_asking same_question confused sleepy drowsy doesnt_remember cant_remember pupil- dizzy slurring passed_out blacked_out",
            ],
        ],
    ),
    ("amputation", &[&[CUT_OFF], &[DIGIT]]),
    (
        "severe-bleeding",
        &[
            &[
                "pumping_out gushing spurting squirting soaking_through soaked_through soaked_in towels_are_soaked wont_stop_bleeding pouring_out",
            ],
            &[
                "cut cuts saw knife glass wound gash leg thigh arm wrist neck hand blood axe artery stabbed",
            ],
        ],
    ),
    ("severe-bleeding", &[&["sangre blut"], &["cut deep "]]),
    (
        "burns",
        &[
            &[HOT],
            &[SPILLED],
            &[PERSON, CHILD, "myself my i arm leg chest hand legs face"],
        ],
    ),
    (
        "eye-injury",
        &[
            &["eye eyes"],
            &[
                "splashed sprayed squirted went_into got_into in_his_eye in_her_eye in_my_eye in_my_eyes in_his_eyes in_her_eyes",
            ],
            &[HOUSEHOLD, "glue cement plaster lime shampoo "],
        ],
    ),
    (
        "chemical-burn",
        &[
            &["acid battery_acid lye caustic drain_cleaner oven_cleaner bleach wet_cement"],
            &[
                "on_my_skin on_my_hand on_his_hand on_her_hand on_my_arm on_my_leg on_his_face on_her_face on_my_face my_hands my_skin his_skin her_skin",
            ],
            &["burn- blister- stinging stings peeling red pain spilled splashed"],
        ],
    ),
    (
        "crush-injury",
        &[
            &[HEAVY],
            &[STUCK_ON],
            &[LIMB],
            &[WITHOUT, "cat_is cat_lying dog_is dog_lying"],
        ],
    ),
    (
        "chemical-burn",
        &[
            &[
                "caustic drain_cleaner drain_unblocker toilet_cleaner oven_cleaner descaler rust_remover limescale_remover paint_stripper bleach wet_cement battery_acid",
            ],
            &[
                "skin my_hand my_hands his_hand her_hand arm arms wrist leg legs thigh knee foot feet his_face her_face my_face neck finger fingers",
            ],
            &["burn- blister- sting- stung peeling turned_white gone_white went_white"],
            &[WITHOUT, "jeans shirt trousers carpet"],
        ],
    ),
    (
        "chemical-burn",
        &[
            &[
                "caustic drain_cleaner drain_unblocker toilet_cleaner oven_cleaner descaler rust_remover paint_stripper battery_acid",
            ],
            &[
                "on_my_skin over_my_skin on_my_hand over_my_hand on_his_hand on_her_hand on_my_arm over_my_arm on_his_arm over_his_arm on_my_wrist over_my_wrist on_my_leg on_his_leg on_her_leg on_my_foot on_his_foot on_his_face on_her_face",
            ],
            &["spilled spilt splashed dripped sprayed"],
        ],
    ),
    (
        "crush-injury",
        &[
            &[HEAVY],
            &[
                "on_his_leg on_his_legs on_her_leg on_her_legs on_my_leg on_my_legs on_his_arm on_her_arm on_my_arm on_his_chest on_her_chest on_my_chest on_his_foot on_her_foot on_my_foot",
            ],
            &["rolled tipped toppled pinned trapped lift_it pull_it get_it_off still_on been_on"],
            &[WITHOUT, "asleep cat dog baby"],
        ],
    ),
    (
        "electric-shock",
        &[
            &["wire socket cable live_wire mains appliance fuse_box plug outlet power_line"],
            &[
                "cant_let_go wont_let_go got_a_shock electric_shock zapped shocked_him shocked_her shocked_me stuck_to_the thrown_back shaking_and",
            ],
        ],
    ),
    (
        "snake-bite",
        &[
            &["puncture- fang two_little_holes two_small_holes two_holes two_dots bite_marks"],
            &["slither- hissed hissing snake grass ankle"],
        ],
    ),
    (
        "marine-injury",
        &[
            &["stingray ray stonefish weever lionfish sea_urchin urchin spine spike barb"],
            &["stepped_on trod_on in_my_foot in_his_foot in_her_foot stabbed_my stung"],
            &["sea beach shallows foot water sand reef pain"],
        ],
    ),
    (
        "embedded-object",
        &[
            &[
                "sticking_out went_right_through impaled embedded stuck_in_his stuck_in_her stuck_in_my",
            ],
            &["rebar nail metal rod glass knife stick branch pole screwdriver"],
            &[LIMB, "stomach belly thigh neck back"],
        ],
    ),
    (
        "missing-child",
        &[
            &[CHILD, "yr_old 6yr 5yr 4yr 3yr 7yr 8yr"],
            &[
                "lost_sight vanished cant_find_my_son cant_find_my_daughter cant_find_him cant_find_her cant_find_my_child cant_find_my_kid has_disappeared just_disappeared is_nowhere nowhere_to gone_missing is_missing wandered_off ran_off not_anywhere",
            ],
        ],
    ),
    (
        "unsafe-at-home-child",
        &[
            &["dad stepdad father stepfather mum mom mother stepmum stepmom uncle"],
            &["hits_me hitting_me beats_me beat_me hurts_me hurt_me locked_me"],
            &[
                "im_9 im_10 im_11 im_12 im_13 im_14 im_15 im_16 im_17 i_am_12 i_am_13 i_am_14 i_am_15 i_am_16 scared_to_go_home afraid_to_go_home",
            ],
        ],
    ),
    (
        "violence-at-home-now",
        &[
            &["husband boyfriend partner ex wife girlfriend dad stepdad father stepfather mother"],
            &[
                "throwing_things hits_me hit_me choking_me strangling hitting_me kicking_me beating_me hitting_mum hitting_mom hitting_her beating_mum beating_mom beating_her punching_me punching_her smashing_everything smashing_up threatening coming_at_me has_a_knife",
            ],
            &["me us scared afraid kids hiding "],
        ],
    ),
    (
        "forced-travel",
        &[
            &["marry marry_me married_off marriage"],
            &["flight plane airport fly flying abroad passport"],
            &[
                "against_my_will forcing_me force_me forced_to_marry dont_want_to_marry dont_want_him took_my_passport has_my_passport hid_my_passport marry_me_to marry_me_off marry_me_there",
            ],
            &[
                "parents dad father mum mom mother family uncle aunt brother brothers relatives they",
            ],
        ],
    ),
    (
        "forced-marriage",
        &[
            &[
                "marry married_off into_a_wedding into_a_marriage into_marriage forced_marriage arranged_marriage",
            ],
            &["against_my_will forcing_me forced_me force_me being_forced marry_me_off locked_me"],
            &[
                "parents dad father mum mom mother family uncle aunt brother brothers relatives they my",
            ],
        ],
    ),
    (
        "intruder-at-home",
        &[
            &[
                "in_the_house at_the_door at_the_window the_window someone_downstairs someone_upstairs the_back_door the_front_door downstairs_and footsteps_downstairs in_my_house in_my_flat in_the_kitchen ",
            ],
            &[
                "footsteps someone_is someones somebody_is somebodys a_man broke break smash- breaking_in trying_to_get_in heard",
            ],
            &["hiding home_alone im_alone scared in_bed locked_myself broke_in breaking_in"],
        ],
    ),
    (
        "ransom-demand",
        &[
            &["ransom pay transfer money wire_them send_them bitcoin"],
            &[
                "have_my they_have_my they_have_him they_have_her got_my holding_my kidnapped taken_my",
            ],
            &["called calling voice crying scream- police hurt kill"],
        ],
    ),
    (
        "unexploded-device",
        &[
            &[
                "bomb artillery_shell old_shell mortar_shell a_mine land_mine grenade mortar missile fins rusty_metal munition ordnance",
            ],
            &[
                "dug_up found digging unearthed in_the_ground in_the_field in_the_woods poking kicking picked_up washed_up metal_detector",
            ],
        ],
    ),
    (
        "aircraft-emergency",
        &[
            &["captain pilot cabin_crew stewardess flight_attendant plane aircraft flight"],
            &[
                "emergency_landing brace_position brace_for said_brace says_brace crash_landing oxygen_masks masks_dropped masks_came_down ditching engine_on_fire",
            ],
        ],
    ),
    (
        "rail-crossing",
        &[
            &[
                "train_line train_tracks on_the_tracks on_the_crossing railway level_crossing barriers railroad ",
            ],
            &["car engine van truck stalled stuck vehicle"],
            &[
                "barrier- coming_down stalled stuck wont_start lights_flashing train_coming broke_down",
            ],
        ],
    ),
    (
        "bus-emergency",
        &[
            &["bus coach minibus"],
            &[
                "on_its_side rolled overturned tipped_over smoke_filling crashed door_wont doors_wont",
            ],
        ],
    ),
    (
        "ferry-emergency",
        &[
            &["ship ferry cruise boat"],
            &[
                "leaning tilting listing taking_on_water abandon_ship muster life_jackets_on sinking",
            ],
            &["ship ferry cruise crew passengers deck cabin"],
        ],
    ),
    (
        "cold-water",
        &[
            &["i_fell i_went_in im_in_the i_am_in_the "],
            &["water lake river sea ice"],
            &["freezing cold icy ice gasping"],
        ],
    ),
    (
        "man-overboard",
        &[
            &[
                "over_the_rail over_the_railing over_the_railings off_the_deck off_the_yacht off_the_boat off_the_ferry off_the_ship",
            ],
            &["yacht boat ship ferry deck skipper sail-"],
            &["went_over just_went fell fallen knocked swept washed"],
            &[PERSON],
            &[
                WITHOUT,
                "phone_fell dropped_my_phone keys_fell hat_fell sunglasses_fell ring_fell wallet_fell bag_fell toy_fell drone_fell",
            ],
        ],
    ),
    (
        "man-overboard",
        &[
            &[
                "overboard fell_in_the_water fell_in_the_sea fell_in_from went_overboard over_the_side fell_off_the_boat fell_off_our_boat off_the_back_of",
            ],
            &["boat sailboat yacht dinghy ship ferry kayak"],
            &[
                WITHOUT,
                "phone_fell dropped_my_phone keys_fell hat_fell sunglasses_fell ring_fell wallet_fell bag_fell toy_fell drone_fell",
            ],
        ],
    ),
    (
        "public-building-fire",
        &[
            &["alarm siren"],
            &["hotel office school hospital shopping_centre mall theatre museum library floor"],
            &[
                "ringing is_it_real do_we_leave should_we_leave going_off went_off is_it_a_drill do_i_go evacuate smoke",
            ],
        ],
    ),
    (
        "trapped-by-fire",
        &[
            &["smoke humo flames fire"],
            &[
                "cant_get_out cannot_get_out cant_leave only_window window_left exit_is_blocked stairs_are_blocked way_out_is_blocked no_way_out door_is_hot trapped_in",
            ],
        ],
    ),
    (
        "electrical-fire",
        &[
            &[
                "socket plug outlet fridge freezer washing_machine dryer charger fuse_box behind_the extension_lead tv",
            ],
            &["crackl- buzzing sparks sparking smoking scorch-"],
            &["smell smells burning plastic smoke burnt"],
        ],
    ),
    (
        "chemical-indoors",
        &[
            &["mixed mixing mix poured"],
            &["bleach chlorine ammonia toilet_cleaner blech limescale drain_cleaner"],
            &[
                "cough- fumes eyes_burn- eyes_sting- eyes_are stinks throat burning choking cant_breathe gas chest",
            ],
        ],
    ),
    (
        "lightning",
        &[
            &["hair skin metal poles"],
            &["standing_up stands_up on_end tingl- buzzing humming"],
            &["storm thunder- lightning field clouds"],
        ],
    ),
    (
        "tsunami",
        &[
            &["sea ocean water "],
            &["pulled_back pulled_way_back went_out gone_out sucked_out receded receding "],
            &["suddenly quickly way_back siren fish earthquake shaking seabed people fast"],
        ],
    ),
    (
        "debris-flow",
        &[
            &["mud boulders rocks "],
            &["gully stream creek river valley ravine hillside"],
            &["roar- rumbl- turned_to rushing rolling"],
        ],
    ),
    (
        "whiteout",
        &[
            &[
                "cant_tell_ground cant_tell_the_ground no_horizon everything_is_white cant_see_my_skis cant_see_the_ground cant_see_my_feet all_white",
            ],
            &["ridge snow ski- mountain slope drop edge fog glacier wind"],
        ],
    ),
    (
        "stranded-injury",
        &[
            &[
                "broke_my_leg cant_walk_any- he_cant_walk she_cant_walk i_cant_walk broken_leg broke_his_leg broke_her_leg broken_ankle broke_my_ankle cant_put_weight leg_is_broken ankle_is_broken twisted_my_knee",
            ],
            &[
                "hike hiking trail mountain forest woods trek no_signal miles_from middle_of_nowhere canyon",
            ],
        ],
    ),
    (
        "wild-food",
        &[
            &[SWALLOWED],
            &["wild hedgerow wild_plant a_root some_leaves a_leaf berries_from"],
            &["numb vomit- sick tingl- shaking dizzy cramp- throat mouth"],
        ],
    ),
    (
        "abdominal-injury",
        &[
            &["belly stomach abdomen tummy"],
            &[
                "hit kicked punched kneed elbowed headbutted rammed tackled steering_wheel handlebar- the_bars seat_belt seatbelt fell_on landed_on crashed",
            ],
            &[
                "swelling swollen is_hard hard_as gone_hard like_a_board pale looks_white went_white gone_white turned_white rigid clammy faint- being_sick vomit- throwing_up",
            ],
            &[WITHOUT, "bug virus flu norovirus baby_kicked"],
        ],
    ),
    (
        "abdominal-injury",
        &[
            &["belly stomach abdomen tummy"],
            &["hit kicked punched steering_wheel handlebar- fell_on crashed "],
            &["swollen is_hard hard_as gone_hard bad_pain pale agony rigid tender"],
        ],
    ),
    (
        "internal-bleeding",
        &[
            &["fell fallen crash- kicked scaffold accident"],
            &["pale white clammy grey cold_sweat"],
            &["heart_is_racing racing fast_pulse dizzy no_blood "],
        ],
    ),
    (
        "abdominal-pain",
        &[
            &["belly stomach tummy abdomen lower_right low_down"],
            &[
                "stabbing agony unbearable_pain pain_is_unbearable doubled_over cant_stand_up cant_straighten worst_pain rock_hard hard_as ",
            ],
        ],
    ),
    (
        "abdominal-pain",
        &[
            &["stabbing agony unbearable_pain pain_is_unbearable sharp_pain"],
            &["on_the_right low_down_on right_side"],
            &["cant_stand straight vomit- sudden- nowhere"],
        ],
    ),
    (
        "choking",
        &[
            &[
                "grabbed_his_throat grabbing_his_throat grabbing_her_throat clutching_his_throat clutching_her_throat holding_his_throat holding_her_throat stuck_in_his_throat stuck_in_her_throat",
            ],
            &["cant_speak cant_talk cant_cough no_sound steak grape meat red blue"],
        ],
    ),
    (
        "child-danger",
        &[
            &[CHILD],
            &["floppy limp grey gray mottled blotchy moaning wont_wake"],
            &[
                "nappy not_had hasnt_had not_drinking not_responding barely_looks barely_drink- barely_open- diaper wee fever drink- feed- respond- ",
            ],
        ],
    ),
    (
        "dislocation",
        &[
            &["shoulder elbow knee kneecap finger hip ankle jaw"],
            &[
                "popped_out out_of_its_socket out_of_place wrong_way wrong_direction sticking_out_to facing_the_wrong",
            ],
        ],
    ),
    (
        "snake-bite",
        &[
            &["zigzag rattle fangs scaly in_the_grass"],
            &["got_me bit strike struck ankle calf hand"],
            &["swell- puffing pain burning black purple ankle"],
        ],
    ),
    (
        "bear-encounter",
        &[
            &["bear grizzly cub cubs"],
            &["metres meters tent staring trail standing charging coming right_in_front "],
            &["now me us standing staring huge coming"],
            &[WITHOUT, "bell spray_price zoo"],
        ],
    ),
    (
        "pet-heat",
        &[
            &[PET, "pug bulldog hamster spaniel collie"],
            &["panting drooling staggering toppling collapsed gums wobbl-"],
            &["car conservatory heat hot_car hot_day in_the_sun summer"],
        ],
    ),
    (
        "trapped-under-rubble",
        &[
            &["ceiling roof building house "],
            &["came_down fell_on_me wall_fell collapsed caved_in"],
            &[
                "im_under im_trapped i_am_under i_am_trapped i_am_stuck cant_move in_the_dark pinned move_only",
            ],
        ],
    ),
    (
        "building-explosion",
        &[
            &["huge_bang massive_bang explosion loud_bang"],
            &[
                "windows glass_everywhere front_of_the_building_is stairs_are dust rubble staircase ",
            ],
        ],
    ),
    (
        "unlawful-confinement",
        &[
            &[
                "locked_me bolted_the_door took_my_keys wont_let_me_leave wont_let_me_out locked_in_by not_going_anywhere hid_my_keys",
            ],
            &[
                "husband he_has he_wont she_wont he_locked she_locked they_wont boyfriend partner boss landlord",
            ],
        ],
    ),
    (
        "dementia-missing",
        &[
            &[
                "grandma gran nan nana granny grandad grandpa mum mom dad mother father old_lady old_man elderly neighbour neighbor husband wife aunt uncle",
            ],
            &[
                "went_out wandered walked_out walked_off hasnt_come_back not_come_back not_back disappeared left_the_house not_home is_missing",
            ],
            &[
                "doesnt_know_her_own doesnt_know_his_own doesnt_know_where_she doesnt_know_where_he gets_confused is_confused very_confused forgets_where forgets_everything bad_memory no_memory",
            ],
            &[WITHOUT, "glasses keys purse recipe remote"],
        ],
    ),
    (
        "dementia-missing",
        &[
            &["alzheimers alzheimer dementia forgetful senile"],
            &[
                "missing is_gone has_gone cant_find_him cant_find_her cant_find_mum cant_find_dad empty_bed bed_is_empty wandered wide_open not_home left_the_house",
            ],
        ],
    ),
    (
        "ice-self-rescue",
        &[
            &["im_in im_up_to i_fell_through i_went_through im_hanging"],
            &["ice hole edge"],
            &["breaks snaps crack- cant_climb cant_get_out armpits"],
        ],
    ),
    (
        "fell-through-ice",
        &[
            &["ice pond frozen lake"],
            &[
                "fell_through broke_through disappeared_into just_disappeared went_through_the can_see_his_arms can_see_her_arms into_a_hole ",
            ],
            &[PERSON],
        ],
    ),
    (
        "cracking-ice",
        &[
            &["ice lake pond frozen"],
            &["crack- groan- creak- white_lines booming"],
            &["im_on im_standing under_me under_my my_boots middle_of"],
        ],
    ),
    (
        "drifting-ice",
        &[
            &["ice floe"],
            &["floating_away drifting_away is_drifting broken_off broke_off gap_is moving_away"],
        ],
    ),
    (
        "capsized-boat",
        &[
            &[WITHOUT, "store storing stored garden rent garage"],
            &["kayak canoe boat dinghy sailboat raft paddleboard"],
            &["upside_down flipped capsized tipped_over turned_over swamped"],
        ],
    ),
    (
        "rip-current",
        &[
            &["swimming swim shore beach waves"],
            &[
                "getting_further further_out pulling_me_out dragging_me_out cant_get_back no_matter_how carried_out",
            ],
        ],
    ),
    (
        "earthquake",
        &[&[
            "everything_is_shaking everything_is_swaying ground_is_shaking house_is_shaking building_is_shaking floor_is_moving walls_are_shaking building_is_swaying room_is_shaking",
        ]],
    ),
    (
        "dust-storm",
        &[
            &["wall_of_dust wall_of_sand sandstorm dust_cloud "],
            &["driving motorway highway road car cant_see bonnet hood"],
            &["coming cant_see wall suddenly"],
        ],
    ),
    (
        "tornado",
        &[&["funnel_cloud spinning_cloud rotating_cloud touched_down"]],
    ),
    (
        "blizzard",
        &[
            &["snow whiteout drifts snowstorm"],
            &[
                "cant_see_the_road lost_the_path lost_the_trail cant_see_the_path blowing_sideways stuck_in_the_car",
            ],
            &["walking wind car drive miles village"],
        ],
    ),
    (
        "electricity-water",
        &[
            &["water leaking flood- dripping coming_through coming_out_of through_the_ceiling"],
            &[
                "socket near_the_lights lights_are fuse_box fusebox light_fitting wiring electrics outlet ",
            ],
            &["through dripping running out_of knee ankle"],
        ],
    ),
    (
        "flood-at-home",
        &[
            &["water"],
            &[
                "over_the_doorstep under_the_door through_the_door coming_into ankle_deep knee_deep up_to_my_ankles rising_in",
            ],
            &["hall house kitchen basement street stairs flat room"],
        ],
    ),
    (
        "fall-alone",
        &[
            &["i_fell ive_fallen i_slipped im_on_the_floor"],
            &["cant_get_up cant_move cant_stand cant_reach"],
            &["alone nobody no_one floor bath bathroom phone"],
        ],
    ),
    (
        "electric-vehicle-crash",
        &[
            &["tesla electric_car ev hybrid"],
            &["crash- hit smashed collided accident"],
            &["smoke hiss- popping crackl- "],
        ],
    ),
    (
        "battery-fire",
        &[
            &["battery batteries powerbank power_bank"],
            &["smoking sparking on_fire flames"],
            &["hissing puffed_up swollen bulging popping hot phone scooter laptop ebike hallway"],
        ],
    ),
    (
        "battery-warning",
        &[
            &["phone laptop power_bank powerbank battery ebike e_bike vape hoverboard tablet"],
            &["swollen swelling bulging puffed_up puffing_up ballooning bloated hissing"],
            &["hot burning leaking smells lifting"],
            &[
                WITHOUT,
                "ankle knee hand foot leg face finger throat took_a",
            ],
        ],
    ),
    (
        "battery-fire",
        &[
            &["scooter ebike e_bike power_bank powerbank laptop phone hoverboard"],
            &["burst_into caught_fire on_fire flames smoking hissing exploded swelling_and"],
            &["charg- battery_burst battery_caught flames fire"],
        ],
    ),
    (
        "lightning-strike",
        &[
            &["lightning flash_and_a_bang struck "],
            &[
                "dropped fell_down fell_to shoes_are collapsed hit_him hit_her struck_him struck_her burns",
            ],
            &[PERSON],
        ],
    ),
    (
        "weapon-threat",
        &[
            &["knife gun machete pistol "],
            &[
                "waving to_my_throat to_my_neck to_my_stomach pointing pulled_a pulled_out threatening at_me at_us",
            ],
            &[PERSON, "me us they"],
        ],
    ),
    (
        "being-followed",
        &[
            &["following_me followed_me been_behind same_man same_guy same_car"],
            &["streets walking turn- blocks crossed dark"],
        ],
    ),
    (
        "threat-now",
        &[
            &[
                "surrounding surrounded_me surrounded_us surrounded_by_men standing_round blocking_my_way wont_let_me_past wont_let_us_past cornered",
            ],
            &["me us men lads guys group gang underpass "],
        ],
    ),
    (
        "kidnapped",
        &[
            &[
                "tied_me im_tied_up boot_of_a_car trunk_of_a locked_in_a_van dont_know_where_they threw_me_in",
            ],
            &["me my im i"],
        ],
    ),
    (
        "gas-smell",
        &[
            &["hiss- leak- rotten_eggs"],
            &["gas_smell gas smell smells stinks reek- stink-"],
            &["boiler pipe cooker stove hob meter hallway hall street house flat kitchen stairs"],
            &[WITHOUT, "fridge- tyre tire radiator water_leak"],
        ],
    ),
    (
        "gas-smell",
        &[
            &["rotten_egg- rotten_eggs smell_gas smells_of_gas smell_of_gas gas_smell hissing "],
            &["smell- stink- reek-"],
            &["kitchen house flat stairs hall cooker stove hob basement street"],
            &[WITHOUT, "how_much price bill"],
        ],
    ),
    (
        "child-discloses-abuse",
        &[
            &[CHILD, "pupil student"],
            &["told_me showed_me whispered said"],
            &[
                "bruises with_a_belt with_the_belt a_belt_mark touches_him touches_her hits_him hits_her hurts_him hurts_her dont_tell not_to_tell",
            ],
        ],
    ),
    (
        "armed-attack",
        &[
            &[
                "gunshots heard_shots shots_fired hear_shots hearing_shots shooting_people someone_shooting loud_bangs gunfire shooter",
            ],
            &[
                "people mall centre center school running hiding storeroom concert shop station screaming",
            ],
        ],
    ),
    (
        "hostage-witness",
        &[
            &["masked_men armed_men men_with_guns hostage- on_their_knees"],
            &["bank shop window see staff through"],
        ],
    ),
    (
        "child-abducted",
        &[
            &[CHILD],
            &[
                "pulled_my dragged_my grabbed_my snatched he_took_my they_took_my someone_took_my man_took_my woman_took_my forced",
            ],
            &["car van drove off stranger someone"],
        ],
    ),
    (
        "abduction-attempt",
        &[
            &[
                "pulling_me dragging_me grabbed_me forcing_me told_me_to_get_in make_me_get_in get_in_his_car walk_with_him go_with_him ",
            ],
            &["car van man guy stranger blade knife he", "someone"],
        ],
    ),
    (
        "robbery",
        &[
            &["give_me_your give_me_the hand_over "],
            &["pin phone wallet bag money purse "],
            &["knife gun twisting shouting threaten- punch- grabbed mugged"],
        ],
    ),
    (
        "break-free",
        &[
            &["holding_me_down pinned_me has_me_by kneeling_on_me wont_let_go_of_me gripping_my"],
            &["he she man someone guy"],
        ],
    ),
    (
        "cpr-child",
        &[
            &[CHILD, "months_old cot crib"],
            &[
                "chest_isnt_moving chest_is_not_moving not_breathing isnt_breathing stopped_breathing lifeless",
            ],
        ],
    ),
    (
        "cut-off-by-tide",
        &[
            &["tide sea water"],
            &[
                "come_up come_right_up cut_off both_sides all_round_us all_around_us rising came_in coming_in",
            ],
            &["cliff- headland island beach sandbank rocks causeway cove"],
        ],
    ),
    (
        "sinking-car",
        &[
            &["car van truck vehicle"],
            &["quay the_water floating_in river lake canal sea pond dock harbour"],
            &["sinking going_under gone_off went_off went_into drove_into filling"],
        ],
    ),
    (
        "flood-at-home",
        &[
            &[WITHOUT, "stain- clean"],
            &["river stream water sewage"],
            &["back_door front_door skirting under_the_door doorstep carpet"],
            &["rising coming_in flowing pouring coming "],
        ],
    ),
    (
        "fall-alone",
        &[
            &[WITHOUT, "sleeps sleep"],
            &[
                "on_the_bathroom_floor im_on_the_floor ive_been_on_the_floor lying_on_the_floor on_the_kitchen_floor",
            ],
            &["im ive i "],
            &[
                "nobody_else no_one_else alone since_this_morning since_last_night all_night for_hours",
            ],
        ],
    ),
    (
        "capsized-boat",
        &[
            &[WITHOUT, "store storing stored garden rent garage"],
            &["kayak canoe dinghy boat"],
            &["went_over gone_over hanging_on holding_on clinging"],
            &["shore water far miles"],
        ],
    ),
    (
        "tornado",
        &[
            &["rope_hanging from_the_cloud from_a_cloud out_of_the_cloud "],
            &["hanging spinning twisting touching"],
            &["ground wider freight_train roar- coming towards"],
        ],
    ),
    (
        "dislocation",
        &[
            &["shoulder elbow knee"],
            &["too_low out_of_shape wrong_shape wont_move_at_all looks_wrong deformed"],
        ],
    ),
    (
        "armed-attack",
        &[
            &["knife machete axe gun sword"],
            &["lunging slashing stabbing swinging attacking shooting running_at"],
            &["people everyone everybody passers strangers crowd us"],
            &[WITHOUT, "game film movie"],
        ],
    ),
    (
        "virtual-kidnapping",
        &[
            &["police officer embassy consulate customs official detective inspector immigration"],
            &["phone call called calling caller line"],
            &["hotel hide hiding isolate room"],
            &[
                "tell_no_one tell_nobody dont_tell not_tell not_to_tell not_telling not_talk_to_anyone keep_it_secret cut_contact",
            ],
            &[WITHOUT, "shooter gunshots shooting gunman stabbing"],
        ],
    ),
    (
        "aggressive-person",
        &[
            &[
                "drunk drunken bloke man guy woman lunatic nutter stranger off_his_head off_her_head",
            ],
            &[
                "smashing_bottles smashing_windows throwing_bottles throwing_stuff throwing_things throwing_chairs kicking_doors kicking_cars lashing_out swinging_at spitting_at screaming_at threatening_people threatening_everyone picking_fights",
            ],
            &[
                "right_here next_to_me near_me in_front_of_me towards_me at_me coming_closer getting_closer bus_stop on_the_bus on_the_train scared opposite_me",
            ],
            &[WITHOUT, "game match film comedy show"],
        ],
    ),
    (
        "aggressive-person",
        &[
            &[
                "smashing kicking punching screaming shouting_at yelling_at on_the_bus on_the_train ",
            ],
            &["chairs seats everybody everyone passengers strangers people himself"],
            &["getting_nearer coming_closer waiting_room scared "],
        ],
    ),
    (
        "rubble-witness",
        &[
            &[
                "building_collapsed house_collapsed roof_collapsed wall_collapsed garage_collapsed ceiling_collapsed shed_collapsed block_collapsed caved_in wall_fell house_fell building_fell roof_fell rubble ruins debris",
            ],
            &["hear heard voice voices knocking tapping calling shouting screaming moaning crying"],
            &["under from_under inside beneath underneath from_the_rubble"],
            &[
                WITHOUT,
                "im_under im_trapped i_am_trapped i_am_under i_am_stuck we_are_trapped were_trapped cannot_move cant_move on_me im_stuck pinned",
            ],
        ],
    ),
    (
        "car-in-flood",
        &[
            &["car van truck taxi engine"],
            &["water flood-"],
            &[
                "up_to_the_door up_to_the_doors up_to_the_window up_to_the_windows up_to_the_bonnet to_the_doors at_the_doors through_the_doors under_the_doors",
            ],
        ],
    ),
    (
        "cut-off-by-tide",
        &[
            &["sea tide waves"],
            &["way_back path_back route_back cant_get_back causeway"],
            &["island islet sandbank sand beach rocks cove cliff-"],
            &["covered rising risen rose came_in came_up cut_off under_water flooded gone_under"],
        ],
    ),
    (
        "being-followed",
        &[
            &["behind_me"],
            &[
                "same_guy same_man same_bloke same_woman stranger some_guy some_man some_bloke this_guy a_man a_guy footsteps",
            ],
            &[
                "streets crossed every_turn when_i_turn speeds_up every_time since_i wherever still_there walking_home",
            ],
            &[
                WITHOUT,
                "queue line_at seat cinema theatre plane class held_the_door",
            ],
        ],
    ),
    (
        "followed-driving",
        &[
            &["car van truck jeep suv"],
            &["behind_me following_me tailing_me every_turn wherever_i_turn"],
            &["driving turn turned still miles road"],
        ],
    ),
];
