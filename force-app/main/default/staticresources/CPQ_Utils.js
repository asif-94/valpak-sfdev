// CPQ_utils

window.utils = ({

    CONSTANTS: {
        DIST_PAGE_TYPE_UPDATE: 'distUpdate',
        // Picklist values for SBQQ__QuoteLine__c.ZVP_Distribution_Type__c
        FRANCHISE_ACCT_TYPE: 'Franchise',
        LOCAL: 'Local',
        OUTBOUND: 'Outbound',
        BULK: 'Bulk',
        SUPPLEMENTS: 'Supplements',
        OTHER: 'Other',
        YYMMDD: 'YYYY-MM-DD',
        MAX_CYCLES: 50, // Variance of cycles allowed
        QTY: { // used for CSS styling
            INIT: '',
            UNDER: 'qty-under',
            OVER: 'qty-over',
            MATCH: 'qty-match',
        },
        TYPE: {
            UPDATE: 'update',
            QUOTE: 'quote',
        },
        SOBJECT_NAMES: {
            CONTRACT: 'Contract',
            QUOTE: 'SBQQ__Quote__c',
        },
        RESTRICT_DAYS: 45,
        AMENDMENT: {
            NEW: 'New',
            RENEWAL: 'Renewal',
            AMENDMENT: 'Amendment',
            ADD_ON: 'Add-On',
            DECOMMISSION: 'Decommission',
        },
        VERSION_STATUS: {
            EXISTING: 'EXISTING',
            NEW: 'NEW',
            PENDING_DELETE: 'PENDING_DELETE'
        }
    },

    ////// LOGGING - ALLOW BROWSER LOGS TO BE TURNED ON/OFF WITHOUT OTHER CODE CHANGES

    SHOW_LOG: false,

    log: function() {
    },
    warn: function() {
    },
    error: function() {
    },

    logInit: function() {
        if (this.SHOW_LOG) {
            this.log = console.log.bind(console);
            this.debug = console.log.bind(console);
            this.warn = console.warn.bind(console);
            this.error = console.error.bind(console);
        } else {
            this.log = function() {
            };
            this.debug = function() {
            };
            this.warn = function() {
            };
            this.error = function() {
            };
        }
    },

    ////// END LOGGING

    parseUrl: function(href) {
        href = href || '';
        var search = href.split('?')[1] || '';
        return search
            .split('&')
            .map(function(item) {
                return item.split('=');
            })
            .reduce(function(map, item) {
                if (item[1]) {
                    map[item[0]] = item[1];
                }
                return map;
            }, {});
    },

    /**
     * Filter distribution quote lines based on local/outbound
     * This function can be used in a filterFn or a findFn
     * e.x. quoteLines.find(utils.filterDistLines.local)
     */
    filterDistLines: {
        local: function(ql) {
            return ql.ZVP_Distribution_Type__c === 'Local' && !ql.SBQQ__Taxable__c;
        },
        localTaxable: function(ql) {
            return ql.ZVP_Distribution_Type__c === 'Local' && ql.SBQQ__Taxable__c;
        },
        outbound: function(ql) {
            return ql.ZVP_Distribution_Type__c === 'Outbound' && !ql.SBQQ__Taxable__c;
        },
        outboundTaxable: function(ql) {
            return ql.ZVP_Distribution_Type__c === 'Outbound' && ql.SBQQ__Taxable__c;
        }
    },

    /**
     * ObjArr = array of some object
     * field = name of property, defaults to 0 if value is falsy
     * filterFn (optional) = function to filter specific objects from array
     */
    sumByField: function(objArr, field, filterFn) {
        if (typeof filterFn !== 'function') {
            filterFn = function(item) {
                return true;
            };
        }
        return objArr
            .filter(filterFn)
            .reduce(function(val, obj) {
                return (obj[field] || 0) + val;
            }, 0);
    },

    /**
     * Compare two objects
     * @param obj1
     * @param obj2
     * @param blacklist - fields to ignore
     * @returns {boolean} true if all non-blacklisted fields are identical
     */
    compareObjects: function(obj1, obj2, blacklist) {
        if (!_.isObject(obj1) || !_.isObject(obj2)) {
            return false;
        }
        blacklist = blacklist || [];
        var valuesMatch = Object
            .keys(obj1)
            .filter(function(currProperty) { // remove keys in blacklist
                return !blacklist.includes(currProperty);
            })
            .every(function(currProperty) {
                if (obj1[currProperty] === obj2[currProperty]) {
                    return true;
                } else if (_.isNil(obj1[currProperty]) && _.isNil(obj2[currProperty])) {
                    return true;
                    // In some cases, a value may be numeric in one case and a string in another case (because HTML input) - but should be considered equal if value same
                } else if (
                    (_.isString(obj1[currProperty]) && _.isNumber(obj2[currProperty])) ||
                    (_.isNumber(obj1[currProperty]) && _.isString(obj2[currProperty]))
                ) {
                    // == will coerce types (e.x. number will be converted to string)
                    return obj1[currProperty] == obj2[currProperty];
                }
            });
        return valuesMatch;
    },

    groupByField: function(objArr, groupByField, filterFn) {
        if (typeof filterFn !== 'function') {
            filterFn = function(item) {
                return true;
            };
        }
        return objArr
            .filter(filterFn)
            .reduce(function(groupedObj, obj) {
                groupedObj[obj[groupByField]] = obj;
                return groupedObj;
            }, {});
    },

    groupByFieldToArr: function(objArr, groupByField, filterFn) {
        if (typeof filterFn !== 'function') {
            filterFn = function(item) {
                return true;
            };
        }
        return objArr
            .filter(filterFn)
            .reduce(function(groupedObj, obj) {
                if (!groupedObj[obj[groupByField]]) {
                    groupedObj[obj[groupByField]] = [];
                }
                groupedObj[obj[groupByField]].push(obj);
                return groupedObj;
            }, {});
    },

    groupByFieldToObj: function(objArr, groupByField, groupedField, filterFn) {
        if (typeof filterFn !== 'function') {
            filterFn = function(item) {
                return true;
            };
        }
        return objArr
            .filter(filterFn)
            .reduce(function(groupedObj, obj) {
                if (!groupedObj[obj[groupByField]]) {
                    groupedObj[obj[groupByField]] = {};
                }
                groupedObj[obj[groupByField]][obj[groupedField]] = obj;
                return groupedObj;
            }, {});
    },

	trimTimeFromDate: function(date) {
        try {
            if(!date) {
                return date;
            } else if(typeof date === 'string') {
                return date.substring(0, 11);
            } else if(date instanceof Date || typeof date.toJSON === 'function') {
                return date.toJSON().substring(0, 10);
            } else {
                var str = JSON.stringify(date);
                if(str) {
                    str = str.substring(0, 10);
                }
                return str;
            }
        } catch(ex) {
            return JSON.stringify(date);
        }
    },
	
    /** Normalizes id's to 15 characters to avoid incorrect matches */
    idIsEq: function(id1, id2) {
        id1 = id1 || '';
        id2 = id2 || '';
        return id1.substring(0, 15) === id2.substring(0, 15);
    },

    // Used for debugging directly in the browser, not in actual code
    // Proxies make it difficult to see what the shape and data of an object is
    deProxy: function(obj) {
        var currIteration = 0;
        var maxDeep = 50;
        var reduce = function(tempObj, currIteration, maxDeep) {
            return Object.keys(tempObj).reduce(function(newObj, key) {
                if (Array.isArray(tempObj[key])) {
                    newObj[key] = tempObj[key].map(function(item) {
                        return reduce(tempObj[key], currIteration, maxDeep);
                    });
                } else if (typeof tempObj[key] === 'object') {
                    if (Object.keys(tempObj[key]).length > 0) {
                        if (currIteration <= maxDeep) {
                            newObj[key] = reduce(tempObj[key], currIteration++, maxDeep);
                        } else {
                            newObj[key] = '__SKIPPED ANYTHING DEEPER__';
                        }
                    } else {
                        newObj[key] = tempObj[key];
                    }
                } else if (typeof tempObj[key] !== 'function') {
                    newObj[key] = tempObj[key];
                }
                return newObj;
            }, {});
        };
        return reduce(obj, currIteration, maxDeep);
    }

});

// Initialize our log based on the log level
// window.utils.logInit();

// POLYFILLS

// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Array/find
// https://tc39.github.io/ecma262/#sec-array.prototype.find
if (!Array.prototype.find) {
    Object.defineProperty(Array.prototype, 'find', {
        value: function(predicate) {
            // 1. Let O be ? ToObject(this value).
            if (this == null) {
                throw new TypeError('"this" is null or not defined');
            }

            var o = Object(this);

            // 2. Let len be ? ToLength(? Get(O, "length")).
            var len = o.length >>> 0;

            // 3. If IsCallable(predicate) is false, throw a TypeError exception.
            if (typeof predicate !== 'function') {
                throw new TypeError('predicate must be a function');
            }

            // 4. If thisArg was supplied, let T be thisArg; else let T be undefined.
            var thisArg = arguments[1];

            // 5. Let k be 0.
            var k = 0;

            // 6. Repeat, while k < len
            while (k < len) {
                // a. Let Pk be ! ToString(k).
                // b. Let kValue be ? Get(O, Pk).
                // c. Let testResult be ToBoolean(? Call(predicate, T, Â« kValue, k, O Â»)).
                // d. If testResult is true, return kValue.
                var kValue = o[k];
                if (predicate.call(thisArg, kValue, k, o)) {
                    return kValue;
                }
                // e. Increase k by 1.
                k++;
            }

            // 7. Return undefined.
            return undefined;
        }
    });
}

// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Array/includes
// https://tc39.github.io/ecma262/#sec-array.prototype.includes
if (!Array.prototype.includes) {
    Object.defineProperty(Array.prototype, 'includes', {
        value: function(searchElement, fromIndex) {

            if (this == null) {
                throw new TypeError('"this" is null or not defined');
            }

            // 1. Let O be ? ToObject(this value).
            var o = Object(this);

            // 2. Let len be ? ToLength(? Get(O, "length")).
            var len = o.length >>> 0;

            // 3. If len is 0, return false.
            if (len === 0) {
                return false;
            }

            // 4. Let n be ? ToInteger(fromIndex).
            //    (If fromIndex is undefined, this step produces the value 0.)
            var n = fromIndex | 0;

            // 5. If n â‰¥ 0, then
            //  a. Let k be n.
            // 6. Else n < 0,
            //  a. Let k be len + n.
            //  b. If k < 0, let k be 0.
            var k = Math.max(n >= 0 ? n : len - Math.abs(n), 0);

            function sameValueZero(x, y) {
                return x === y || (typeof x === 'number' && typeof y === 'number' && isNaN(x) && isNaN(y));
            }

            // 7. Repeat, while k < len
            while (k < len) {
                // a. Let elementK be the result of ? Get(O, ! ToString(k)).
                // b. If SameValueZero(searchElement, elementK) is true, return true.
                if (sameValueZero(o[k], searchElement)) {
                    return true;
                }
                // c. Increase k by 1.
                k++;
            }

            // 8. Return false
            return false;
        }
    });
}

// es6 promise polyfill to ensure we can support IE
// https://cdn.jsdelivr.net/npm/es6-promise/dist/es6-promise.auto.min.js
// https://github.com/stefanpenner/es6-promise
! function(t, e) {
    "object" == typeof exports && "undefined" != typeof module ? module.exports = e() : "function" == typeof define && define.amd ? define(e) : t.ES6Promise = e()
}(this, function() {
    "use strict";

    function t(t) {
        var e = typeof t;
        return null !== t && ("object" === e || "function" === e)
    }

    function e(t) {
        return "function" == typeof t
    }

    function n(t) {
        B = t
    }

    function r(t) {
        G = t
    }

    function o() {
        return function() {
            return process.nextTick(a)
        }
    }

    function i() {
        return "undefined" != typeof z ? function() {
            z(a)
        } : c()
    }

    function s() {
        var t = 0,
            e = new J(a),
            n = document.createTextNode("");
        return e.observe(n, {
                characterData: !0
            }),
            function() {
                n.data = t = ++t % 2
            }
    }

    function u() {
        var t = new MessageChannel;
        return t.port1.onmessage = a,
            function() {
                return t.port2.postMessage(0)
            }
    }

    function c() {
        var t = setTimeout;
        return function() {
            return t(a, 1)
        }
    }

    function a() {
        for (var t = 0; t < W; t += 2) {
            var e = V[t],
                n = V[t + 1];
            e(n), V[t] = void 0, V[t + 1] = void 0
        }
        W = 0
    }

    function f() {
        try {
            var t = Function("return this")().require("vertx");
            return z = t.runOnLoop || t.runOnContext, i()
        } catch (e) {
            return c()
        }
    }

    function l(t, e) {
        var n = this,
            r = new this.constructor(p);
        void 0 === r[Z] && O(r);
        var o = n._state;
        if (o) {
            var i = arguments[o - 1];
            G(function() {
                return P(o, r, i, n._result)
            })
        } else E(n, r, t, e);
        return r
    }

    function h(t) {
        var e = this;
        if (t && "object" == typeof t && t.constructor === e) return t;
        var n = new e(p);
        return g(n, t), n
    }

    function p() {}

    function v() {
        return new TypeError("You cannot resolve a promise with itself")
    }

    function d() {
        return new TypeError("A promises callback cannot return that same promise.")
    }

    function _(t) {
        try {
            return t.then
        } catch (e) {
            return nt.error = e, nt
        }
    }

    function y(t, e, n, r) {
        try {
            t.call(e, n, r)
        } catch (o) {
            return o
        }
    }

    function m(t, e, n) {
        G(function(t) {
            var r = !1,
                o = y(n, e, function(n) {
                    r || (r = !0, e !== n ? g(t, n) : S(t, n))
                }, function(e) {
                    r || (r = !0, j(t, e))
                }, "Settle: " + (t._label || " unknown promise"));
            !r && o && (r = !0, j(t, o))
        }, t)
    }

    function b(t, e) {
        e._state === tt ? S(t, e._result) : e._state === et ? j(t, e._result) : E(e, void 0, function(e) {
            return g(t, e)
        }, function(e) {
            return j(t, e)
        })
    }

    function w(t, n, r) {
        n.constructor === t.constructor && r === l && n.constructor.resolve === h ? b(t, n) : r === nt ? (j(t, nt.error), nt.error = null) : void 0 === r ? S(t, n) : e(r) ? m(t, n, r) : S(t, n)
    }

    function g(e, n) {
        e === n ? j(e, v()) : t(n) ? w(e, n, _(n)) : S(e, n)
    }

    function A(t) {
        t._onerror && t._onerror(t._result), T(t)
    }

    function S(t, e) {
        t._state === $ && (t._result = e, t._state = tt, 0 !== t._subscribers.length && G(T, t))
    }

    function j(t, e) {
        t._state === $ && (t._state = et, t._result = e, G(A, t))
    }

    function E(t, e, n, r) {
        var o = t._subscribers,
            i = o.length;
        t._onerror = null, o[i] = e, o[i + tt] = n, o[i + et] = r, 0 === i && t._state && G(T, t)
    }

    function T(t) {
        var e = t._subscribers,
            n = t._state;
        if (0 !== e.length) {
            for (var r = void 0, o = void 0, i = t._result, s = 0; s < e.length; s += 3) r = e[s], o = e[s + n], r ? P(n, r, o, i) : o(i);
            t._subscribers.length = 0
        }
    }

    function M(t, e) {
        try {
            return t(e)
        } catch (n) {
            return nt.error = n, nt
        }
    }

    function P(t, n, r, o) {
        var i = e(r),
            s = void 0,
            u = void 0,
            c = void 0,
            a = void 0;
        if (i) {
            if (s = M(r, o), s === nt ? (a = !0, u = s.error, s.error = null) : c = !0, n === s) return void j(n, d())
        } else s = o, c = !0;
        n._state !== $ || (i && c ? g(n, s) : a ? j(n, u) : t === tt ? S(n, s) : t === et && j(n, s))
    }

    function x(t, e) {
        try {
            e(function(e) {
                g(t, e)
            }, function(e) {
                j(t, e)
            })
        } catch (n) {
            j(t, n)
        }
    }

    function C() {
        return rt++
    }

    function O(t) {
        t[Z] = rt++, t._state = void 0, t._result = void 0, t._subscribers = []
    }

    function k() {
        return new Error("Array Methods must be provided an Array")
    }

    function F(t) {
        return new ot(this, t).promise
    }

    function Y(t) {
        var e = this;
        return new e(U(t) ? function(n, r) {
            for (var o = t.length, i = 0; i < o; i++) e.resolve(t[i]).then(n, r)
        } : function(t, e) {
            return e(new TypeError("You must pass an array to race."))
        })
    }

    function q(t) {
        var e = this,
            n = new e(p);
        return j(n, t), n
    }

    function D() {
        throw new TypeError("You must pass a resolver function as the first argument to the promise constructor")
    }

    function K() {
        throw new TypeError("Failed to construct 'Promise': Please use the 'new' operator, this object constructor cannot be called as a function.")
    }

    function L() {
        var t = void 0;
        if ("undefined" != typeof global) t = global;
        else if ("undefined" != typeof self) t = self;
        else try {
            t = Function("return this")()
        } catch (e) {
            throw new Error("polyfill failed because global object is unavailable in this environment")
        }
        var n = t.Promise;
        if (n) {
            var r = null;
            try {
                r = Object.prototype.toString.call(n.resolve())
            } catch (e) {}
            if ("[object Promise]" === r && !n.cast) return
        }
        t.Promise = it
    }
    var N = void 0;
    N = Array.isArray ? Array.isArray : function(t) {
        return "[object Array]" === Object.prototype.toString.call(t)
    };
    var U = N,
        W = 0,
        z = void 0,
        B = void 0,
        G = function(t, e) {
            V[W] = t, V[W + 1] = e, W += 2, 2 === W && (B ? B(a) : X())
        },
        H = "undefined" != typeof window ? window : void 0,
        I = H || {},
        J = I.MutationObserver || I.WebKitMutationObserver,
        Q = "undefined" == typeof self && "undefined" != typeof process && "[object process]" === {}.toString.call(process),
        R = "undefined" != typeof Uint8ClampedArray && "undefined" != typeof importScripts && "undefined" != typeof MessageChannel,
        V = new Array(1e3),
        X = void 0;
    X = Q ? o() : J ? s() : R ? u() : void 0 === H && "function" == typeof require ? f() : c();
    var Z = Math.random().toString(36).substring(2),
        $ = void 0,
        tt = 1,
        et = 2,
        nt = {
            error: null
        },
        rt = 0,
        ot = function() {
            function t(t, e) {
                this._instanceConstructor = t, this.promise = new t(p), this.promise[Z] || O(this.promise), U(e) ? (this.length = e.length, this._remaining = e.length, this._result = new Array(this.length), 0 === this.length ? S(this.promise, this._result) : (this.length = this.length || 0, this._enumerate(e), 0 === this._remaining && S(this.promise, this._result))) : j(this.promise, k())
            }
            return t.prototype._enumerate = function(t) {
                for (var e = 0; this._state === $ && e < t.length; e++) this._eachEntry(t[e], e)
            }, t.prototype._eachEntry = function(t, e) {
                var n = this._instanceConstructor,
                    r = n.resolve;
                if (r === h) {
                    var o = _(t);
                    if (o === l && t._state !== $) this._settledAt(t._state, e, t._result);
                    else if ("function" != typeof o) this._remaining--, this._result[e] = t;
                    else if (n === it) {
                        var i = new n(p);
                        w(i, t, o), this._willSettleAt(i, e)
                    } else this._willSettleAt(new n(function(e) {
                        return e(t)
                    }), e)
                } else this._willSettleAt(r(t), e)
            }, t.prototype._settledAt = function(t, e, n) {
                var r = this.promise;
                r._state === $ && (this._remaining--, t === et ? j(r, n) : this._result[e] = n), 0 === this._remaining && S(r, this._result)
            }, t.prototype._willSettleAt = function(t, e) {
                var n = this;
                E(t, void 0, function(t) {
                    return n._settledAt(tt, e, t)
                }, function(t) {
                    return n._settledAt(et, e, t)
                })
            }, t
        }(),
        it = function() {
            function t(e) {
                this[Z] = C(), this._result = this._state = void 0, this._subscribers = [], p !== e && ("function" != typeof e && D(), this instanceof t ? x(this, e) : K())
            }
            return t.prototype["catch"] = function(t) {
                return this.then(null, t)
            }, t.prototype["finally"] = function(t) {
                var n = this,
                    r = n.constructor;
                return e(t) ? n.then(function(e) {
                    return r.resolve(t()).then(function() {
                        return e
                    })
                }, function(e) {
                    return r.resolve(t()).then(function() {
                        throw e
                    })
                }) : n.then(t, t)
            }, t
        }();
    return it.prototype.then = l, it.all = F, it.race = Y, it.resolve = h, it.reject = q, it._setScheduler = n, it._setAsap = r, it._asap = G, it.polyfill = L, it.Promise = it, it.polyfill(), it
});