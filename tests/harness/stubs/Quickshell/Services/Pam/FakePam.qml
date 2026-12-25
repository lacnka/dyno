pragma Singleton
import QtQuick

// What the fake PAM stack does (tests only).
//   mode: "normal"        - asks "Password: ", accepts `password`
//         "hang"          - asks, then never answers a response
//         "start-fail"    - start() fails
//         "maxtries"      - a wrong password ends with MaxTries
//         "locked-account"- a wrong password ends with an error message first
//         "info-first"    - sends an information message before asking
QtObject {
    property string mode: "normal"
    property string password: "correct horse"
    property int starts: 0
    property int responses: 0
    property int aborts: 0
    property int maxActive: 0

    function reset() {
        mode = "normal"; starts = 0; responses = 0; aborts = 0; maxActive = 0
    }
}
