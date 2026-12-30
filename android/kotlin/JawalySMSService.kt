import android.util.Base64
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

class JawalySMSService(appId: String, appSecret: String) {
    init {
        require(appId.isNotBlank() && appSecret.isNotBlank()) { "Missing credentials" }
    }

    private val baseUrl = "https://api-sms.4jawaly.com/api/v1/account/area/"
    private val authorization = "Basic " + Base64.encodeToString(
        "$appId:$appSecret".toByteArray(Charsets.UTF_8), Base64.NO_WRAP
    )

    sealed class Result<out T> {
        data class Success<T>(val data: T) : Result<T>()
        data class Error(val message: String) : Result<Nothing>()
    }

    private suspend fun <T> request(
        path: String,
        body: JSONObject? = null,
        decode: (JSONObject) -> T
    ): Result<T> = withContext(Dispatchers.IO) {
        try {
            val connection = URL(baseUrl + path).openConnection() as HttpURLConnection
            try {
                connection.connectTimeout = 10_000
                connection.readTimeout = 30_000
                connection.instanceFollowRedirects = false
                connection.setRequestProperty("Authorization", authorization)
                connection.setRequestProperty("Accept", "application/json")
                if (body != null) {
                    val bytes = body.toString().toByteArray(Charsets.UTF_8)
                    connection.requestMethod = "POST"
                    connection.doOutput = true
                    connection.setFixedLengthStreamingMode(bytes.size)
                    connection.setRequestProperty("Content-Type", "application/json")
                    connection.outputStream.use { it.write(bytes) }
                }
                val status = connection.responseCode
                if (status !in 200..299) return@withContext Result.Error("HTTP $status")
                val data = JSONObject(connection.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() })
                if (data.optInt("code", 200) != 200) Result.Error(data.optString("message", "API error"))
                else Result.Success(decode(data))
            } finally {
                connection.disconnect()
            }
        } catch (cancelled: CancellationException) {
            throw cancelled
        } catch (e: Exception) {
            Result.Error(e.message ?: "Request failed")
        }
    }

    suspend fun sendSMS(message: String, numbers: List<String>, sender: String): Result<String> {
        if (message.isBlank() || sender.isBlank() || numbers.isEmpty() || numbers.any { it.isBlank() })
            return Result.Error("Message, sender and recipients are required")
        val sms = JSONObject().put("text", message).put("numbers", JSONArray(numbers)).put("sender", sender)
        val body = JSONObject().put("messages", JSONArray().put(sms))
        return request("sms/send", body) { json ->
            val first = json.optJSONArray("messages")?.optJSONObject(0)
            if (first != null && !first.isNull("err_text") && first.optString("err_text").isNotBlank())
                error(first.getString("err_text"))
            check(!json.isNull("job_id") && json.optString("job_id").isNotBlank()) { "Missing job_id" }
            json.getString("job_id")
        }
    }

    suspend fun checkBalance(): Result<Double> = request("me/packages") { it.getDouble("total_balance") }

    suspend fun getSenders(): Result<List<Map<String, Any>>> = request("senders") { json ->
        val items = json.getJSONArray("items")
        List(items.length()) { i ->
            val item = items.getJSONObject(i)
            mapOf(
                "sender_name" to item.getString("sender_name"),
                "is_default" to (item.optInt("is_default") == 1 || item.optBoolean("is_default"))
            )
        }
    }
}
