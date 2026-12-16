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


view : Data -> Html msg
view data =
    div []
        [ View.pageHeader "Design"
            "How Euler moves Cardano to post-quantum keys"
            [ p [ class "lede" ] [ text data.keys.summary ] ]
        , View.section "Ledger state Euler adds"
            [ ul [] (List.map (\s -> li [ class "mono" ] [ text s ]) data.keys.stateMaps) ]
        , View.section "How each key moves to PQ"
            [ div [ class "tablebox" ]
                [ table [ class "keys" ]
                    [ thead [] [ tr [] [ th [] [ text "Key" ], th [] [ text "How it moves" ], th [] [ text "Ledger state" ], th [] [ text "At PQ Enabled" ], th [] [ text "Testnet" ] ] ]
                    , tbody []
                        (List.map
                            (\r ->
                                tr []
                                    [ td [ class "k" ] [ text r.key ]
                                    , td [] [ span [ class ("pill mech-" ++ r.mechanism) ] [ text (mechanismLabel r.mechanism) ], br [] [], text r.how ]
                                    , td [] [ text r.state ]
                                    , td [] [ text r.atPqBump ]
                                    , td [ class "mono" ] [ text (Maybe.withDefault "—" r.release) ]
                                    ]
                            )
                            data.keys.rows
                        )
                    ]
                ]
            ]
        , View.section "Decisions"
            [ ol [ class "decisions" ]
                (List.map (\d -> li [] [ strong [] [ text d.decision ], br [] [], span [ class "muted" ] [ text d.why ] ]) data.decisions.decisions)
            ]
        , View.section "Open questions"
            [ ul [] (List.map (\q -> li [] [ text q ]) data.decisions.openQuestions) ]
        , View.section "CIP drafts"
            (List.map
                (\c ->
                    article [ class "cip" ]
                        [ h3 []
                            [ a [ href c.url ] [ text ("#" ++ String.fromInt c.pr ++ " " ++ c.title) ]
                            , span [ class ("pill status-" ++ c.planStatus) ]
                                [ text
                                    (case c.planStatus of
                                        "later-work" ->
                                            "Later work"

                                        "companion" ->
                                            "Companion CIP"

                                        "in-euler-revised" ->
                                            "In Euler, revised"

                                        _ ->
                                            "In Euler, needs revising"
                                    )
                                ]
                            ]
                        , p [ class "muted" ] [ text (c.authors ++ " · " ++ c.category) ]
                        , p [] [ text c.summary ]
                        , ul [] (List.map (\r -> li [] [ text r ]) c.revisions)
                        ]
                )
                data.cips.drafts
            )
        , View.section "CIPs the plan still needs"
            [ div [ class "tablebox" ]
                [ table []
                    [ thead [] [ tr [] [ th [] [ text "CIP" ], th [] [ text "Due" ], th [] [ text "Scope" ], th [] [ text "Task" ] ] ]
                    , tbody [] (List.map (\n -> tr [] [ td [] [ strong [] [ text n.title ] ], td [ class "nowrap" ] [ text n.due ], td [] [ text n.scope ], td [ class "mono" ] [ text (Maybe.withDefault "—" n.task) ] ]) data.cips.needed)
                    ]
                ]
            ]
        ]
