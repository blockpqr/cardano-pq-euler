module Page.Budget exposing (view)

{-| Each budget line item, tied to the Euler work that delivers it.
-}

import Data exposing (Data, LineItem, Part)
import Html exposing (..)
import Html.Attributes exposing (..)
import Route
import View


coverageLabel : String -> String
coverageLabel c =
    case c of
        "covered" ->
            "Covered"

        "partial" ->
            "Partly covered"

        "ecosystem" ->
            "Mostly ecosystem"

        other ->
            other


coverageColour : String -> String
coverageColour c =
    case c of
        "covered" ->
            "good"

        "partial" ->
            "warn"

        _ ->
            "ecosystem"


colour : String -> Attribute msg
colour c =
    attribute "style" ("--c: var(--" ++ c ++ ")")


view : Data -> Html msg
view data =
    case data.proposal of
        Just prop ->
            page data prop

        Nothing ->
            p [] [ text "That page doesn't exist." ]


page : Data -> Data.Proposal -> Html msg
page data prop =
    let
        items =
            Data.proposalItems prop

        count c =
            List.length (List.filter (\( _, li ) -> li.coverage == c) items)
    in
    div []
        [ View.pageHeader "Budget"
            prop.title
            [ p [ class "lede" ] [ text prop.lede ]
            , p [ class "muted" ] [ text ("Theme: " ++ prop.theme ++ ". The groundwork comes first on this page, then the work, then the ask.") ]
            ]
        , japanese prop.japanese
        , Html.section [ class "block" ]
            [ head_ "1 · Why" "Cardano's signatures need replacing."
            , p [ class "budget-why" ] [ text data.meta.headline ]
            ]
        , howWeWork prop.howWeWork
        , Html.section [ class "block" ]
            [ head_ "3 · Groundwork" "Agreed in the open, before the ask."
            , div [ class "agreed-strip" ]
                [ a [ class "agreed-tile", Route.href Route.Design ] [ span [ class "fit-n" ] [ text (String.fromInt (List.length data.decisions.decisions)) ], span [ class "fit-k" ] [ text "design decisions recorded" ] ]
                , a [ class "agreed-tile", Route.href Route.Design ] [ span [ class "fit-n" ] [ text (String.fromInt (List.length data.cips.drafts)) ], span [ class "fit-k" ] [ text "CIP drafts revised in the open" ] ]
                , consensusTile items
                ]
            , ol [ class "trail" ] (List.map trailStep prop.trail)
            ]
        , Html.section [ class "block" ]
            [ head_ "4 · The work" "What BlockPQR delivers."
            , p [ class "budget-why" ]
                [ text
                    (String.fromInt (List.length items)
                        ++ " line items in "
                        ++ String.fromInt (List.length prop.parts)
                        ++ " parts. Our work delivers "
                        ++ String.fromInt (count "covered")
                        ++ " in full and "
                        ++ String.fromInt (count "partial")
                        ++ " in part; "
                        ++ String.fromInt (count "ecosystem")
                        ++ " rests mostly on ecosystem partners building on the tools, formats and specs we provide."
                    )
                ]
            , div [ class "part-index" ]
                (List.map
                    (\part ->
                        div [ class "part-card" ]
                            [ span [ class "part-id" ] [ text part.id ]
                            , h3 [] [ text part.title ]
                            , p [ class "part-sub" ] [ text part.subtitle ]
                            , ul []
                                (List.map
                                    (\li_ -> li [ attribute "style" ("--c: var(--" ++ coverageColour li_.coverage ++ ")") ] [ span [ class "mono" ] [ text li_.id ], text li_.title ])
                                    part.lineItems
                                )
                            ]
                    )
                    prop.parts
                )
            , div [ class "cov-legend" ]
                (List.map (\( k, _ ) -> span [ attribute "style" ("--c: var(--" ++ coverageColour k ++ ")") ] [ Html.i [] [], text (coverageLabel k) ]) prop.coverageKey)
            ]
        , div [ class "budget-parts" ] (List.map (partBlock data) prop.parts)
        , if List.isEmpty prop.notMapped then
            text ""

          else
            div [ class "budget-notes" ]
                (List.map (\( t, n ) -> div [ class "budget-note" ] [ h3 [] [ text t ], p [] [ text n ] ]) prop.notMapped)
        , Html.section [ class "block" ]
            [ head_ "5 · The ask" prop.askTitle
            , runway prop.requests
            ]
        , div [ class "requests" ] (List.map request prop.requests)
        , Html.section [ class "block" ]
            [ head_ "6 · Still open" "Where your input shapes the plan." ]
        , addOns prop.addOns
        , inputBlock prop.input
        ]


head_ : String -> String -> Html msg
head_ kicker title_ =
    div [ class "section-head" ] [ span [ class "kicker" ] [ text kicker ], h2 [] [ text title_ ] ]


consensusTile : List ( Part, LineItem ) -> Html msg
consensusTile items =
    let
        agreed =
            List.length (List.filter (\( _, li ) -> Maybe.map .status li.consensus == Just "agreed") items)
    in
    div [ class "agreed-tile" ]
        [ span [ class "fit-n" ] [ text (String.fromInt agreed ++ " / " ++ String.fromInt (List.length items)) ]
        , span [ class "fit-k" ] [ text "line items resting on agreed decisions" ]
        ]


trailStep : Data.TrailStep -> Html msg
trailStep st =
    li [ class ("trail-step " ++ st.status) ]
        [ span [ class "trail-dot" ] []
        , span [ class "trail-when" ] [ text st.when ]
        , h3 [] [ text st.title ]
        , p [] [ text st.text ]
        ]


japanese : { title : String, paragraphs : List String, note : String } -> Html msg
japanese j =
    Html.section [ class "jp-summary", lang "ja" ]
        (h2 [] [ text j.title ]
            :: List.map (\t -> p [] [ text t ]) j.paragraphs
            ++ [ p [ class "jp-note", lang "en" ] [ text j.note ] ]
        )


inputBlock : { title : String, intro : String, ways : List { label : String, text : String, href : String } } -> Html msg
inputBlock i =
    Html.section [ class "input-block" ]
        [ div [ class "section-head" ]
            [ span [ class "kicker" ] [ text "根回し · Your turn" ]
            , h2 [] [ text i.title ]
            , p [] [ text i.intro ]
            ]
        , div [ class "input-grid" ]
            (List.map
                (\w ->
                    let
                        inner =
                            [ strong [] [ text w.label ], span [] [ text w.text ] ]
                    in
                    if String.isEmpty w.href then
                        div [ class "input-way" ] inner

                    else
                        a [ class "input-way", href w.href ] (inner ++ [ span [ class "arrow" ] [ text "→" ] ])
                )
                i.ways
            )
        ]


{-| 1234567 becomes "1,234,567".
-}
ada : Int -> String
ada n =
    let
        go s =
            if String.length s <= 3 then
                s

            else
                go (String.dropRight 3 s) ++ "," ++ String.right 3 s
    in
    go (String.fromInt n)


{-| The two proposals end to end, January 2027 to March 2028, with the combined total.
-}
runway : List Data.Request -> Html msg
runway rs =
    div [ class "runway" ]
        [ div [ class "runway-bar" ]
            (List.indexedMap
                (\i r ->
                    div [ class ("runway-seg r" ++ String.fromInt i) ]
                        [ span [ class "runway-step" ] [ text r.step ]
                        , strong [] [ text r.name ]
                        , span [ class "runway-term" ] [ text r.term ]
                        ]
                )
                rs
            )
        , p [ class "runway-total" ] [ span [] [ text "Both proposals" ], strong [] [ text (ada (List.sum (List.map .totalAda rs)) ++ " ADA") ] ]
        ]


request : Data.Request -> Html msg
request r =
    let
        total =
            Basics.max 1 r.totalAda

        share n =
            String.fromFloat (toFloat n / toFloat total * 100) ++ "%"

        engineering =
            r.payments |> List.map .ada |> List.sum |> Basics.max 1
    in
    Html.section [ class "request" ]
        [ div [ class "request-total" ]
            [ span [ class "kicker" ] [ text r.step ]
            , h2 [ class "request-name" ] [ text r.name ]
            , div [ class "request-amount" ] [ strong [] [ text (ada r.totalAda) ], span [] [ text "ADA" ] ]
            , p [ class "muted" ] [ text (r.usdNote ++ " · " ++ r.term) ]
            , p [ class "request-basis" ] [ text r.basis ]
            ]
        , div [ class "request-alloc" ]
            [ div [ class "alloc-bar", attribute "aria-hidden" "true" ]
                (List.indexedMap (\i a -> Html.i [ class ("a" ++ String.fromInt i), style "width" (share a.ada) ] []) r.allocation)
            , ul [ class "alloc-list" ]
                (List.indexedMap
                    (\i a ->
                        li [ class ("a" ++ String.fromInt i) ]
                            [ span [ class "alloc-dot" ] []
                            , div [] [ strong [] [ text a.label ], span [] [ text a.detail ] ]
                            , span [ class "alloc-ada" ] [ text (ada a.ada) ]
                            ]
                    )
                    r.allocation
                )
            ]
        , div [ class "request-pay" ]
            [ h3 [] [ text "Engineering payments" ]
            , ol [ class "pay-steps" ]
                (List.map
                    (\pmt ->
                        li []
                            [ span [ class "pay-when" ] [ text pmt.when ]
                            , strong [] [ text (ada pmt.ada) ]
                            , span [ class "pay-share" ] [ text (String.fromInt (round (toFloat pmt.ada / toFloat engineering * 100)) ++ "%") ]
                            ]
                    )
                    r.payments
                )
            , p [ class "muted" ] [ text r.paymentNote ]
            ]
        ]


howWeWork : Data.AddOns -> Html msg
howWeWork a =
    Html.section [ class "howwework" ]
        [ div [ class "section-head" ]
            [ span [ class "kicker" ] [ text "2 · How we'll work" ]
            , h2 [] [ text "Customer value first." ]
            , p [] [ text a.intro ]
            ]
        , div [ class "practice-grid" ]
            (List.map
                (\pt ->
                    div [ class "practice" ]
                        [ span [ class "practice-term", lang "ja" ] [ text pt.term ]
                        , h3 [] [ text pt.label ]
                        , p [] [ text pt.text ]
                        ]
                )
                a.points
            )
        ]


addOns : Data.AddOns -> Html msg
addOns a =
    Html.section [ class "addons" ]
        [ div [ class "section-head" ]
            [ span [ class "kicker" ] [ text "Alongside the security work" ]
            , h2 [] [ text a.title ]
            , p [ class "muted" ] [ text a.intro ]
            ]
        , div [ class "addon-grid" ]
            (List.indexedMap
                (\i pt -> div [ class "addon" ] [ span [ class "addon-n" ] [ text (String.padLeft 2 '0' (String.fromInt (i + 1))) ], h3 [] [ text pt.label ], p [] [ text pt.text ] ])
                a.points
            )
        , p [ class "addon-note" ] [ text a.note ]
        ]


partBlock : Data -> Part -> Html msg
partBlock data part =
    Html.section [ class "block" ]
        [ div [ class "section-head" ]
            [ span [ class "kicker" ] [ text (part.id ++ " · " ++ part.subtitle) ]
            , h2 [] [ text part.title ]
            , p [ class "muted" ] [ text part.summary ]
            ]
        , div [ class "budget-grid" ] (List.map (lineItemCard data) part.lineItems)
        ]


lineItemCard : Data -> LineItem -> Html msg
lineItemCard data li =
    let
        tasks =
            List.filterMap (Data.taskById data) li.tasks
    in
    article [ class "budget-item", colour (coverageColour li.coverage), id li.id ]
        [ div [ class "obj-top" ]
            [ span [ class "obj-area" ] [ text li.id ]
            , span [ class "obj-fit" ] [ text (coverageLabel li.coverage) ]
            ]
        , h3 [] [ text li.title ]
        , case li.consensus of
            Just c ->
                p [ class ("consensus " ++ c.status) ]
                    [ strong []
                        [ text
                            (if c.status == "agreed" then
                                "Agreed"

                             else
                                "Open for input"
                            )
                        ]
                    , text c.basis
                    ]

            Nothing ->
                text ""
        , div [ class "obj-pair" ]
            [ div [] [ span [] [ text "What has to happen" ], p [] [ text li.whatHasToHappen ] ]
            , div [] [ span [] [ text "Success looks like" ], p [] [ text li.success ] ]
            , div [ class "euler" ] [ span [] [ text "How Euler delivers it" ], p [] [ text li.howEulerDeliversIt ] ]
            ]
        , if String.isEmpty li.notes then
            text ""

          else
            p [ class "budget-aside" ] [ text li.notes ]
        , View.workstreamChips data li.workstreams
        , if List.isEmpty li.releases then
            text ""

          else
            div [ class "chips" ] (List.map (View.releaseChip data) li.releases)
        , details []
            [ summary [] [ text (String.fromInt (List.length tasks) ++ " tasks") ]
            , View.taskTable data True tasks
            ]
        ]
