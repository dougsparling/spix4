module Shared.Msg exposing (..)

{-| -}


{-| Normally, this value would live in "Shared.elm"
but that would lead to a circular dependency import cycle.

For that reason, both `Shared.Model` and `Shared.Msg` are in their
own file, so they can be imported by `Effect.elm`

-}
type Msg
    = NoOp
    | Event EventType


type EventType
    = Line LineData
    | Choices ChoiceData
    | Dialogue DialogueData
    | Prompt PromptData
    | Blank
    | Unsupported


type alias LineData =
    { text : String
    , color : String
    }


type alias DialogueData =
    { name : String
    , text : String
    }


type alias PromptData =
    { label : String
    }


type alias Choice =
    { key : String
    , text : String
    }


type alias ChoiceData =
    List Choice
