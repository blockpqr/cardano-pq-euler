module Data exposing
    ( CipDraft
    , Cips
    , Data
    , Decision
    , Decisions
    , KeyRow
    , Keys
    , Lane
    , Meta
    , Milestone
    , Stage
    , WireItem
    , LaterItem
    , Quarter
    , NeededCip
    , Ownership(..)
    , LineItem
    , Part
    , Plan
    , PlanItem
    , Proposal
    , Release
    , Request
    , AddOns
    , TrailStep
    , Strategy
    , StrategyKpi
    , StrategyObjective
    , Team
    , Window
    , WorkTask
    , Workstream
    , load
    , planItemsForTasks
    , primaryOwner
    , proposalItems
    , releaseById
    , taskById
    , taskTeam
    , tasksForTeam
    , tasksForWorkstream
    , teamById
    , teamRole
    , windowById
    , workstreamById
    )

{-| All planning data lives in site/data/\*.json. This module decodes it.
-}

import Dict exposing (Dict)
import Http
import Json.Decode as D exposing (Decoder)
import Task exposing (Task)



-- TYPES


type alias Data =
    { meta : Meta
    , teams : List Team
    , windows : List Window
    , workstreams : List Workstream
    , tasks : List WorkTask
    , plan : Plan
    , releases : List Release
    , keys : Keys
    , proposal : Maybe Proposal
    , cips : Cips
    , decisions : Decisions
    , strategy : Strategy
    }


type alias Meta =
    { title : String
    , kicker : String
    , headline : String
    , reassure : String
    , asOf : String
    , status : String
    , summary : String
    , milestones : List Milestone
    , quarters : List Quarter
    , stages : List Stage
    , wire : List WireItem
    , later : List LaterItem
    }


type alias LaterItem =
    { tag : String
    , ref : String
    , title : String
    , text : String
    }


type alias Quarter =
    { label : String
    , range : String
    , theme : String
    }


{-| A readiness stage, entered at `month` (offset from 1 January 2027).
-}
type alias Stage =
    { label : String
    , month : Float
    , when : String
    }


{-| One item on the front page's rotating channel.
-}
type alias WireItem =
    { pill : String
    , title : String
    , meta : String
    , points : List String
    , link : Maybe { label : String, href : String }
    }


type alias Milestone =
    { label : String
    , month : Float
    , key : Bool
    , date : Maybe String
    }


type alias Team =
    { id : String
    , code : String
    , name : String
    , carriedBy : String
    , scope : String
    }


type alias Window =
    { id : Int
    , label : String
    , range : String
    , summary : String
    }


type Ownership
    = Primary
    | Contributes


type alias Workstream =
    { id : String
    , name : String
    , summary : String
    , impact : String
    , owners : List ( String, Ownership )
    , ioWorkPackage : Maybe String
    , minPQ : Bool
    , addedInEulerPlan : Bool
    , description : String
    , cips : List ( Int, String )
    , cipNote : Maybe String
    }


type alias WorkTask =
    { id : String
    , workstream : String
    , window : Int
    , title : String
    , evidence : String
    , source : String
    , sourceOwner : Maybe String
    , team : Maybe String
    , cips : List Int
    }


type alias Lane =
    { id : String
    , name : String
    , summary : String
    , team : Maybe String
    }


type alias Strategy =
    { title : String
    , url : String
    , approved : String
    , why : List String
    , fitKey : List ( String, String )
    , objectives : List StrategyObjective
    , kpis : List StrategyKpi
    , notMapped : List String
    }


type alias StrategyObjective =
    { area : String
    , pillar : String
    , group : String
    , title : String
    , aim : String
    , fit : String
    , euler : String
    , workstreams : List String
    , planItems : List String
    }


type alias StrategyKpi =
    { metric : String
    , target : String
    , euler : String
    }


type alias PlanItem =
    { id : String
    , lane : String
    , label : String
    , durationMonths : Float
    , dependsOn : List String
    , refs : String
    , tasks : List String
    , workstreams : List String
    , deferrable : Bool
    , laterWork : Bool
    , startMonth : Maybe Float
    , endMonth : Maybe Float
    , floatMonths : Maybe Float
    , critical : Bool
    }


type alias Plan =
    { note : String
    , codeCompleteTargetMonth : Float
    , lanes : List Lane
    , items : List PlanItem
    }


type alias Release =
    { id : String
    , title : String
    , shows : String
    , dueMonth : Maybe Float
    , teams : List String
    , evidence : String
    , tasks : List String
    , status : String
    }


type alias Keys =
    { summary : String
    , stateMaps : List String
    , rows : List KeyRow
    }


type alias KeyRow =
    { key : String
    , mechanism : String
    , how : String
    , state : String
    , atPqBump : String
    , release : Maybe String
    , tasks : List String
    }


type alias Proposal =
    { title : String
    , lede : String
    , askTitle : String
    , theme : String
    , requests : List Request
    , trail : List TrailStep
    , japanese : { title : String, paragraphs : List String, note : String }
    , input : { title : String, intro : String, ways : List { label : String, text : String, href : String } }
    , howWeWork : AddOns
    , addOns : AddOns
    , coverageKey : List ( String, String )
    , parts : List Part
    , notMapped : List ( String, String )
    }


type alias TrailStep =
    { when : String
    , status : String
    , title : String
    , text : String
    }


type alias AddOns =
    { title : String
    , intro : String
    , points : List { label : String, term : String, text : String }
    , note : String
    }


type alias Request =
    { name : String
    , step : String
    , basis : String
    , term : String
    , totalAda : Int
    , usdNote : String
    , allocation : List { label : String, detail : String, ada : Int }
    , payments : List { when : String, ada : Int }
    , paymentNote : String
    }


type alias Part =
    { id : String
    , title : String
    , subtitle : String
    , summary : String
    , lineItems : List LineItem
    }


type alias LineItem =
    { id : String
    , title : String
    , whatHasToHappen : String
    , success : String
    , coverage : String
    , howEulerDeliversIt : String
    , notes : String
    , consensus : Maybe { status : String, basis : String }
    , teams : List String
    , workstreams : List String
    , tasks : List String
    , releases : List String
    }


type alias Cips =
    { drafts : List CipDraft
    , needed : List NeededCip
    }


type alias CipDraft =
    { pr : Int
    , url : String
    , title : String
    , authors : String
    , category : String
    , planStatus : String
    , summary : String
    , revisions : List String
    }


type alias NeededCip =
    { title : String
    , due : String
    , scope : String
    , task : Maybe String
    }


type alias Decisions =
    { decisions : List Decision
    , openQuestions : List String
    }


type alias Decision =
    { id : String
    , decision : String
    , why : String
    }



-- LOADING


load : (Result Http.Error Data -> msg) -> Cmd msg
load toMsg =
    Task.succeed Data
        |> taskAndMap (get "meta" metaDecoder)
        |> taskAndMap (get "teams" (D.list teamDecoder))
        |> taskAndMap (get "windows" (D.list windowDecoder))
        |> taskAndMap (get "workstreams" (D.list workstreamDecoder))
        |> taskAndMap (get "tasks" (D.list taskDecoder))
        |> taskAndMap (get "plan" planDecoder)
        |> taskAndMap (get "releases" (D.list releaseDecoder))
        |> taskAndMap (get "keys" keysDecoder)
        |> taskAndMap (optional "proposal" proposalDecoder)
        |> taskAndMap (get "cips" cipsDecoder)
        |> taskAndMap (get "decisions" decisionsDecoder)
        |> taskAndMap (get "strategy" strategyDecoder)
        |> Task.attempt toMsg


{-| A data file that may be absent: the budget stays out of the repository until it is published.
-}
optional : String -> Decoder a -> Task Http.Error (Maybe a)
optional name decoder =
    get name decoder
        |> Task.map Just
        |> Task.onError
            (\err ->
                case err of
                    Http.BadStatus 404 ->
                        Task.succeed Nothing

                    _ ->
                        Task.fail err
            )


taskAndMap : Task x a -> Task x (a -> b) -> Task x b
taskAndMap ta tf =
    Task.map2 (|>) ta tf


get : String -> Decoder a -> Task Http.Error a
get name decoder =
    Http.task
        { method = "GET"
        , headers = []
        , url = "data/" ++ name ++ ".json"
        , body = Http.emptyBody
        , resolver = Http.stringResolver (resolve name decoder)
        , timeout = Nothing
        }


resolve : String -> Decoder a -> Http.Response String -> Result Http.Error a
resolve name decoder response =
    case response of
        Http.GoodStatus_ _ body ->
            D.decodeString decoder body
                |> Result.mapError (\e -> Http.BadBody (name ++ ".json: " ++ D.errorToString e))

        Http.BadUrl_ u ->
            Err (Http.BadUrl u)

        Http.Timeout_ ->
            Err Http.Timeout

        Http.NetworkError_ ->
            Err Http.NetworkError

        Http.BadStatus_ meta _ ->
            Err (Http.BadStatus meta.statusCode)



-- DECODERS


andMap : Decoder a -> Decoder (a -> b) -> Decoder b
andMap =
    D.map2 (|>)


req : String -> Decoder a -> Decoder (a -> b) -> Decoder b
req name dec =
    andMap (D.field name dec)


opt : String -> Decoder a -> Decoder (Maybe a -> b) -> Decoder b
opt name dec =
    andMap (D.oneOf [ D.field name (D.nullable dec), D.succeed Nothing ])


withDefault : String -> Decoder a -> a -> Decoder (a -> b) -> Decoder b
withDefault name dec fallback =
    andMap (D.oneOf [ D.field name dec, D.succeed fallback ])


metaDecoder : Decoder Meta
metaDecoder =
    D.succeed Meta
        |> req "title" D.string
        |> req "kicker" D.string
        |> req "headline" D.string
        |> req "reassure" D.string
        |> req "asOf" D.string
        |> req "status" D.string
        |> req "summary" D.string
        |> req "milestones"
            (D.list
                (D.succeed Milestone
                    |> req "label" D.string
                    |> req "month" D.float
                    |> withDefault "key" D.bool False
                    |> withDefault "date" (D.map Just D.string) Nothing
                )
            )
        |> req "quarters" (D.list (D.map3 Quarter (D.field "label" D.string) (D.field "range" D.string) (D.field "theme" D.string)))
        |> req "stages"
            (D.list
                (D.succeed Stage
                    |> req "label" D.string
                    |> req "month" D.float
                    |> req "when" D.string
                )
            )
        |> req "wire"
            (D.list
                (D.succeed WireItem
                    |> req "pill" D.string
                    |> req "title" D.string
                    |> req "meta" D.string
                    |> req "points" (D.list D.string)
                    |> withDefault "link" (D.map Just (D.map2 (\l h -> { label = l, href = h }) (D.field "label" D.string) (D.field "href" D.string))) Nothing
                )
            )
        |> req "later" (D.list (D.map4 LaterItem (D.field "tag" D.string) (D.field "ref" D.string) (D.field "title" D.string) (D.field "text" D.string)))


teamDecoder : Decoder Team
teamDecoder =
    D.succeed Team
        |> req "id" D.string
        |> req "code" D.string
        |> req "name" D.string
        |> req "carriedBy" D.string
        |> req "scope" D.string


windowDecoder : Decoder Window
windowDecoder =
    D.succeed Window
        |> req "id" D.int
        |> req "label" D.string
        |> req "range" D.string
        |> req "summary" D.string


ownershipDecoder : Decoder Ownership
ownershipDecoder =
    D.string
        |> D.andThen
            (\s ->
                if s == "primary" then
                    D.succeed Primary

                else
                    D.succeed Contributes
            )


workstreamDecoder : Decoder Workstream
workstreamDecoder =
    D.succeed Workstream
        |> req "id" D.string
        |> req "name" D.string
        |> req "summary" D.string
        |> req "impact" D.string
        |> req "owners" (D.keyValuePairs ownershipDecoder)
        |> opt "ioWorkPackage" D.string
        |> req "minPQ" D.bool
        |> req "addedInEulerPlan" D.bool
        |> req "description" D.string
        |> req "cips" (D.list (D.map2 Tuple.pair (D.field "pr" D.int) (D.field "coverage" D.string)))
        |> opt "cipNote" D.string


taskDecoder : Decoder WorkTask
taskDecoder =
    D.succeed WorkTask
        |> req "id" D.string
        |> req "workstream" D.string
        |> req "window" D.int
        |> req "title" D.string
        |> req "evidence" D.string
        |> req "source" D.string
        |> opt "sourceOwner" D.string
        |> opt "team" D.string
        |> req "cips" (D.list D.int)


planDecoder : Decoder Plan
planDecoder =
    D.succeed Plan
        |> req "note" D.string
        |> req "codeCompleteTargetMonth" D.float
        |> req "lanes"
            (D.list
                (D.succeed Lane
                    |> req "id" D.string
                    |> req "name" D.string
                    |> req "summary" D.string
                    |> opt "team" D.string
                )
            )
        |> req "items" (D.list planItemDecoder)


planItemDecoder : Decoder PlanItem
planItemDecoder =
    D.succeed PlanItem
        |> req "id" D.string
        |> req "lane" D.string
        |> req "label" D.string
        |> req "durationMonths" D.float
        |> req "dependsOn" (D.list D.string)
        |> req "refs" D.string
        |> req "tasks" (D.list D.string)
        |> req "workstreams" (D.list D.string)
        |> req "deferrable" D.bool
        |> req "laterWork" D.bool
        |> opt "startMonth" D.float
        |> opt "endMonth" D.float
        |> opt "floatMonths" D.float
        |> req "critical" D.bool


releaseDecoder : Decoder Release
releaseDecoder =
    D.succeed Release
        |> req "id" D.string
        |> req "title" D.string
        |> req "shows" D.string
        |> opt "dueMonth" D.float
        |> req "teams" (D.list D.string)
        |> req "evidence" D.string
        |> req "tasks" (D.list D.string)
        |> req "status" D.string


keysDecoder : Decoder Keys
keysDecoder =
    D.succeed Keys
        |> req "summary" D.string
        |> req "stateMaps" (D.list D.string)
        |> req "rows"
            (D.list
                (D.succeed KeyRow
                    |> req "key" D.string
                    |> req "mechanism" D.string
                    |> req "how" D.string
                    |> req "state" D.string
                    |> req "atPqBump" D.string
                    |> opt "release" D.string
                    |> req "tasks" (D.list D.string)
                )
            )


proposalDecoder : Decoder Proposal
proposalDecoder =
    D.succeed Proposal
        |> req "title" D.string
        |> req "lede" D.string
        |> req "askTitle" D.string
        |> req "theme" D.string
        |> req "requests" (D.list requestDecoder)
        |> req "trail" (D.list (D.map4 TrailStep (D.field "when" D.string) (D.field "status" D.string) (D.field "title" D.string) (D.field "text" D.string)))
        |> req "japanese" (D.map3 (\t ps n -> { title = t, paragraphs = ps, note = n }) (D.field "title" D.string) (D.field "paragraphs" (D.list D.string)) (D.field "note" D.string))
        |> req "input"
            (D.map3 (\t i ws -> { title = t, intro = i, ways = ws })
                (D.field "title" D.string)
                (D.field "intro" D.string)
                (D.field "ways" (D.list (D.map3 (\l x h -> { label = l, text = x, href = h }) (D.field "label" D.string) (D.field "text" D.string) (D.field "href" D.string))))
            )
        |> req "howWeWork"
            (D.map4 AddOns
                (D.field "title" D.string)
                (D.field "intro" D.string)
                (D.field "points" (D.list (D.map3 (\l j t -> { label = l, term = j, text = t }) (D.field "label" D.string) (D.oneOf [ D.field "term" D.string, D.succeed "" ]) (D.field "text" D.string))))
                (D.succeed "")
            )
        |> req "addOns"
            (D.map4 AddOns
                (D.field "title" D.string)
                (D.field "intro" D.string)
                (D.field "points" (D.list (D.map3 (\l j t -> { label = l, term = j, text = t }) (D.field "label" D.string) (D.oneOf [ D.field "term" D.string, D.succeed "" ]) (D.field "text" D.string))))
                (D.field "note" D.string)
            )
        |> req "coverageKey" (D.keyValuePairs D.string)
        |> req "parts" (D.list partDecoder)
        |> req "notMapped" (D.list (D.map2 Tuple.pair (D.field "title" D.string) (D.field "note" D.string)))


requestDecoder : Decoder Request
requestDecoder =
    D.succeed Request
        |> req "name" D.string
        |> req "step" D.string
        |> req "basis" D.string
        |> req "term" D.string
        |> req "totalAda" D.int
        |> req "usdNote" D.string
        |> req "allocation" (D.list (D.map3 (\l d a -> { label = l, detail = d, ada = a }) (D.field "label" D.string) (D.field "detail" D.string) (D.field "ada" D.int)))
        |> req "payments" (D.list (D.map2 (\w a -> { when = w, ada = a }) (D.field "when" D.string) (D.field "ada" D.int)))
        |> req "paymentNote" D.string


partDecoder : Decoder Part
partDecoder =
    D.succeed Part
        |> req "id" D.string
        |> req "title" D.string
        |> req "subtitle" D.string
        |> req "summary" D.string
        |> req "lineItems" (D.list lineItemDecoder)


lineItemDecoder : Decoder LineItem
lineItemDecoder =
    D.succeed LineItem
        |> req "id" D.string
        |> req "title" D.string
        |> req "whatHasToHappen" D.string
        |> req "success" D.string
        |> req "coverage" D.string
        |> req "howEulerDeliversIt" D.string
        |> req "notes" D.string
        |> withDefault "consensus" (D.map Just (D.map2 (\s b -> { status = s, basis = b }) (D.field "status" D.string) (D.field "basis" D.string))) Nothing
        |> req "teams" (D.list D.string)
        |> req "workstreams" (D.list D.string)
        |> req "tasks" (D.list D.string)
        |> req "releases" (D.list D.string)


cipsDecoder : Decoder Cips
cipsDecoder =
    D.succeed Cips
        |> req "drafts"
            (D.list
                (D.succeed CipDraft
                    |> req "pr" D.int
                    |> req "url" D.string
                    |> req "title" D.string
                    |> req "authors" D.string
                    |> req "category" D.string
                    |> req "planStatus" D.string
                    |> req "summary" D.string
                    |> req "revisions" (D.list D.string)
                )
            )
        |> req "needed"
            (D.list
                (D.succeed NeededCip
                    |> req "title" D.string
                    |> req "due" D.string
                    |> req "scope" D.string
                    |> opt "task" D.string
                )
            )


strategyDecoder : Decoder Strategy
strategyDecoder =
    D.succeed Strategy
        |> req "title" D.string
        |> req "url" D.string
        |> req "approved" D.string
        |> req "why" (D.list D.string)
        |> req "fitKey" (D.list (D.map2 Tuple.pair (D.index 0 D.string) (D.index 1 D.string)))
        |> req "objectives"
            (D.list
                (D.succeed StrategyObjective
                    |> req "area" D.string
                    |> req "pillar" D.string
                    |> req "group" D.string
                    |> req "title" D.string
                    |> req "aim" D.string
                    |> req "fit" D.string
                    |> req "euler" D.string
                    |> req "workstreams" (D.list D.string)
                    |> req "planItems" (D.list D.string)
                )
            )
        |> req "kpis"
            (D.list
                (D.succeed StrategyKpi
                    |> req "metric" D.string
                    |> req "target" D.string
                    |> req "euler" D.string
                )
            )
        |> req "notMapped" (D.list D.string)


decisionsDecoder : Decoder Decisions
decisionsDecoder =
    D.succeed Decisions
        |> req "decisions"
            (D.list
                (D.succeed Decision
                    |> req "id" D.string
                    |> req "decision" D.string
                    |> req "why" D.string
                )
            )
        |> req "openQuestions" (D.list D.string)



-- LOOKUPS


teamById : Data -> String -> Maybe Team
teamById data id =
    List.filter (\t -> t.id == id) data.teams |> List.head


windowById : Data -> Int -> Maybe Window
windowById data id =
    List.filter (\w -> w.id == id) data.windows |> List.head


workstreamById : Data -> String -> Maybe Workstream
workstreamById data id =
    List.filter (\w -> w.id == id) data.workstreams |> List.head


taskById : Data -> String -> Maybe WorkTask
taskById data id =
    List.filter (\t -> t.id == id) data.tasks |> List.head


releaseById : Data -> String -> Maybe Release
releaseById data id =
    List.filter (\r -> r.id == id) data.releases |> List.head


tasksForWorkstream : Data -> String -> List WorkTask
tasksForWorkstream data wsId =
    List.filter (\t -> t.workstream == wsId) data.tasks


{-| The team that owns a task: its own `team` if set, otherwise its workstream's primary owner.
-}
taskTeam : Data -> WorkTask -> Maybe String
taskTeam data t =
    case t.team of
        Just team ->
            Just team

        Nothing ->
            workstreamById data t.workstream |> Maybe.andThen primaryOwner


tasksForTeam : Data -> String -> List WorkTask
tasksForTeam data teamId =
    List.filter (\t -> taskTeam data t == Just teamId) data.tasks


primaryOwner : Workstream -> Maybe String
primaryOwner ws =
    ws.owners
        |> List.filter (\( _, o ) -> o == Primary)
        |> List.head
        |> Maybe.map Tuple.first


teamRole : String -> Workstream -> Maybe Ownership
teamRole teamId ws =
    Dict.get teamId (Dict.fromList ws.owners)


planItemsForTasks : Data -> List String -> List PlanItem
planItemsForTasks data taskIds =
    List.filter (\i -> List.any (\t -> List.member t taskIds) i.tasks) data.plan.items


proposalItems : Proposal -> List ( Part, LineItem )
proposalItems proposal =
    List.concatMap (\p -> List.map (\li -> ( p, li )) p.lineItems) proposal.parts
