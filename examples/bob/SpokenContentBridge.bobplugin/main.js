var items = [
    ['en', 'en-US'],
    ['zh-Hans', 'zh-CN'],
    ['zh-Hant', 'zh-TW'],
];

var langMap = new Map(items);

function supportLanguages() {
    return items.map(function (pair) {
        return pair[0];
    });
}

function tts(query, completion) {
    if (readOption('autodiscoverhelper', 'true') !== 'true') {
        completion({ error: makeError('api', 'autoDiscoverHelper is disabled in this plugin configuration.') });
        return;
    }

    var normalizedLang = langMap.get(query.lang);
    if (!normalizedLang) {
        completion({ error: makeError('unsupported_language', 'Unsupported Bob language code: ' + query.lang) });
        return;
    }

    fetchLauncherState(function (stateError, state) {
        if (stateError) {
            completion({ error: stateError });
            return;
        }

        var payload = {
            text: query.text,
            language: normalizedLang,
            voiceId: preferredVoiceForLanguage(normalizedLang),
            rate: rateForLanguage(normalizedLang)
        };

        $http.request({
            method: 'POST',
            url: 'http://127.0.0.1:' + state.port + '/v1/synthesize',
            header: {
                'Content-Type': 'application/json',
                'X-Spoken-Content-Bridge-Token': state.token
            },
            body: payload,
            handler: function (resp) {
                if (resp.error) {
                    completion({ error: makeError('network', 'Could not reach the local Spoken Content bridge helper.') });
                    return;
                }

                if (!resp.data) {
                    completion({ error: makeError('api', 'The local Spoken Content bridge helper returned an empty response.') });
                    return;
                }

                if (resp.data.error) {
                    completion({ error: makeError(resp.data.error.type || 'api', resp.data.error.message || 'The local Spoken Content bridge helper returned an error.') });
                    return;
                }

                if (!resp.data.audioURL) {
                    completion({ error: makeError('api', 'The local Spoken Content bridge helper did not return audioURL.') });
                    return;
                }

                completion({
                    result: {
                        type: 'url',
                        value: resp.data.audioURL,
                        raw: resp.data
                    }
                });
            }
        });
    });
}

function fetchLauncherState(callback) {
    $http.request({
        method: 'GET',
        url: 'http://127.0.0.1:57990/v1/state',
        header: {
            'Accept': 'application/json'
        },
        handler: function (resp) {
            if (resp.error) {
                callback(makeError('network', 'Could not reach the Spoken Content bridge launcher on 127.0.0.1:57990.'), null);
                return;
            }

            if (!resp.data) {
                callback(makeError('api', 'The launcher returned an empty response.'), null);
                return;
            }

            if (resp.data.error) {
                callback(makeError(resp.data.error.type || 'api', resp.data.error.message || 'The launcher is not ready.'), null);
                return;
            }

            if (!resp.data.port || !resp.data.token) {
                callback(makeError('api', 'The launcher response did not include a helper port and token.'), null);
                return;
            }

            callback(null, resp.data);
        }
    });
}

function preferredVoiceForLanguage(language) {
    if (language === 'en-US') {
        return trimToNull(readOption('preferredvoice.en.us', ''));
    }

    if (language === 'zh-CN') {
        return trimToNull(readOption('preferredvoice.zh.cn', ''));
    }

    return null;
}

function rateForLanguage(language) {
    var raw = '1.0';
    if (language === 'en-US') {
        raw = readOption('rate.en.us', '1.0');
    } else if (language === 'zh-CN') {
        raw = readOption('rate.zh.cn', '1.0');
    }

    var parsed = parseFloat(raw);
    if (isNaN(parsed) || parsed <= 0) {
        return 1.0;
    }
    if (parsed < 0.5) {
        return 0.5;
    }
    if (parsed > 2.0) {
        return 2.0;
    }
    return parsed;
}

function readOption(identifier, fallback) {
    var value = $option[identifier];
    if (value === undefined || value === null) {
        return fallback;
    }
    return value;
}

function trimToNull(value) {
    if (value === undefined || value === null) {
        return null;
    }

    var trimmed = String(value).trim();
    return trimmed.length === 0 ? null : trimmed;
}

function makeError(type, message) {
    return {
        type: type,
        message: message
    };
}
