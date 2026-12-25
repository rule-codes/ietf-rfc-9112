#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Calendar
    import Calendar_Gregorian
    import IETF_RFC_5322
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    extension Allocations {
        // CEILING: A pipeline keeps the requests it waits on in an array, which the first one makes.
        @Test
        func `IETF.RFC.9112.Connection.Pipeline.append(_:at:)`() {
            let request = IETF.RFC.`9110`.Message.Request<Int>(method: .get, target: .asterisk)
            let month = Calendar.Gregorian.Year.Month(year: 2000, month: .january)
            let moment = IETF.RFC.`5322`.DateTime(time: Calendar.Moment<Calendar.Gregorian.Date>(date: month.first))
            var pipeline = IETF.RFC.`9112`.Connection.Pipeline()
            Self.record("IETF.RFC.`9112`.Connection.Pipeline.append(_:at:)", expected: 1) {
                Benchmark.consume(pipeline.append(request, at: moment))
            }
        }
    }
#endif
