module Page.Design exposing (view)

import Data exposing (Data)
import Html exposing (..)
import Html.Attributes exposing (..)
import View


mechanismLabel : String -> String
mechanismLabel m =
    case m of
        "existing-cert-new-field" ->
            "Existing certificate, new field"

        "pool-update-cert" ->
            "Pool re-registration or update certificate (CIP-0175)"

        "existing-cert-existing-field" ->
            "Existing certificate or field"

        "existing-cert-unchanged" ->
            "Existing certificate, unchanged"

        "governance-action" ->
            "Governance action"

        "no-certificate" ->
            "No certificate"

        "later-work" ->
            "Later work"

        other ->
            other


mechanismColour : String -> String
mechanismColour m =
    case m of
        "existing-cert-new-field" ->
            "accent"

        "pool-update-cert" ->
            "consensus"

        "existing-cert-existing-field" ->
            "network"

        "existing-cert-unchanged" ->
            "network"

        "governance-action" ->
            "research"

        "later-work" ->
            "crit"

        _ ->
            "ecosystem"


statusLabel : String -> String
statusLabel s =
    case s of
        "later-work" ->
            "Later work"

        "companion" ->
            "Companion CIP"

        "in-euler-revised" ->
            "In Euler, revised"

        _ ->
            "In Euler, needs revising"


statusColour : String -> String
statusColour s =
    case s of
        "later-work" ->
            "warn"

        "companion" ->
            "good"

        "in-euler-revised" ->
            "accent"

        _ ->
            "consensus"


colour : String -> Attribute msg
colour c =
    attribute "style" ("--c: var(--" ++ c ++ ")")


head_ : String -> String -> Html msg
head_ kicker title_ =
    div [ class "section-head" ] [ span [ class "kicker" ] [ text kicker ], h2 [] [ text title_ ] ]


view : Data -> Html msg
view data =
    div []
        [ View.pageHeader "Design"
            "How Euler moves Cardano to post-quantum keys"
            [ p [ class "lede" ] [ text data.keys.summary ] ]
        , Html.section [ class "block" ]
            [ head_ "Ledger state" "What Euler adds to the ledger."
            , div [ class "state-grid" ] (List.indexedMap (\i st -> div [ class "state-card" ] [ span [ class "state-n" ] [ text (String.padLeft 2 '0' (String.fromInt (i + 1))) ], p [] [ text st ] ]) data.keys.stateMaps)
            ]
        , Html.section [ class "block" ]
            [ head_ "Key by key" "How each key moves to post-quantum."
            , div [ class "key-grid" ] (List.map (keyCard data) data.keys.rows)
            ]
        , Html.section [ class "block" ]
            [ head_ "Decisions" "What we've settled, and why."
            , ol [ class "decision-grid" ]
                (List.map
                    (\d ->
                        li [ class "decision" ]
                            [ span [ class "decision-id" ] [ text d.id ]
                            , p [ class "decision-what" ] [ text d.decision ]
                            , p [ class "decision-why" ] [ span [] [ text "Why" ], text d.why ]
                            ]
                    )
                    data.decisions.decisions
                )
            ]
        , Html.section [ class "block" ]
            [ head_ "Open questions" "Still to decide."
            , ul [ class "question-list" ] (List.map (\q -> li [] [ span [ class "q-mark", attribute "aria-hidden" "true" ] [ text "?" ], p [] [ text q ] ]) data.decisions.openQuestions)
            ]
        , Html.section [ class "block" ]
            [ head_ "CIPs" "The drafts behind the design."
            , div [ class "cip-grid" ]
                (List.map
                    (\c ->
                        article [ class "cip", colour (statusColour c.planStatus) ]
                            [ div [ class "cip-top" ]
                                [ a [ class "cip-pr", href c.url ] [ text ("#" ++ String.fromInt c.pr) ]
                                , span [ class "cip-status" ] [ text (statusLabel c.planStatus) ]
                                ]
                            , h3 [] [ a [ href c.url ] [ text c.title ] ]
                            , p [ class "cip-by" ] [ text (c.authors ++ " · " ++ c.category) ]
                            , p [] [ text c.summary ]
                            , if List.isEmpty c.revisions then
                                text ""

                              else
                                details []
                                    [ summary [] [ text (String.fromInt (List.length c.revisions) ++ " notes on this draft") ]
                                    , ul [] (List.map (\r -> li [] [ text r ]) c.revisions)
                                    ]
                            ]
                    )
                    data.cips.drafts
                )
            ]
        , Html.section [ class "block" ]
            [ head_ "Still to write" "CIPs the plan still needs."
            , div [ class "needed-grid" ]
                (List.map
                    (\n ->
                        div [ class "needed" ]
                            [ div [ class "cip-top" ] [ span [ class "needed-due" ] [ text n.due ], span [ class "mono muted" ] [ text (Maybe.withDefault "" n.task) ] ]
                            , h3 [] [ text n.title ]
                            , p [] [ text n.scope ]
                            ]
                    )
                    data.cips.needed
                )
            ]
        ]


keyCard : Data -> Data.KeyRow -> Html msg
keyCard data r =
    let
        release =
            case r.release of
                Just id ->
                    let
                        w =
                            Data.releaseById data id
                                |> Maybe.andThen .dueMonth
                                |> Maybe.map (\m -> (ceiling m - 1) // 3)
                                |> Maybe.withDefault 4
                    in
                    span [ class ("key-rel w" ++ String.fromInt w), title "First on public testnet" ] [ text ("Testnet " ++ id) ]

                Nothing ->
                    text ""
    in
    article [ class "key-card", colour (mechanismColour r.mechanism) ]
        [ div [ class "key-top" ]
            [ h3 [] [ text r.key ]
            , release
            ]
        , span [ class "key-mech" ] [ text (mechanismLabel r.mechanism) ]
        , p [ class "key-how" ] [ text r.how ]
        , div [ class "key-facts" ]
            [ div [] [ span [] [ text "Ledger state" ], p [] [ text r.state ] ]
            , div [] [ span [] [ text "At PQ Enabled" ], p [] [ text r.atPqBump ] ]
            ]
        ]
